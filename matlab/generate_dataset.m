function generate_dataset(preset, opts)
%GENERATE_DATASET Build the simulated dataset as .mat shards + manifest.csv.
%   generate_dataset("quick")   480 examples, for testing the pipeline (seconds)
%   generate_dataset("full")    16,000 examples, about 0.5 GB (several minutes)
%
%   Output: <project>/data/sim/<Version>[_quick]/
%     train/, val/, test/   one .mat per class and SNR, e.g. train/PSK_snr+04.mat
%                           variables: iq (n x L complex single, unit RMS per row),
%                           label, label_id (0-based), sublabel (cell), snr_db, fs
%     manifest.csv          one row per example: file, row, labels, nominal and
%                           measured SNR, and every generator/impairment setting
%     config.json           settings used, for reproducibility
%
%   Each split uses its own random seed, so train/val/test never share examples.

arguments
    preset (1,1) string {mustBeMember(preset, ["quick", "full"])} = "quick"
    opts.Version (1,1) string = "v1"
    opts.Seed (1,1) double = 2026
end

cfg.preset     = preset;
cfg.seed       = opts.Seed;
cfg.fs         = 12e3;
cfg.L          = 4096;
cfg.margin     = 512;                          % extra samples each side, cropped away
cfg.classes    = ["AM", "FM", "FSK", "PSK", "NOISE"];
cfg.snrs       = -10:2:20;
cfg.splits     = ["train", "val", "test"];
cfg.split_frac = [0.70 0.15 0.15];
if preset == "quick"
    cfg.n_per_class_snr = 6;
else
    cfg.n_per_class_snr = 200;
end

here    = fileparts(mfilename('fullpath'));
dirName = opts.Version;
if preset == "quick", dirName = dirName + "_quick"; end
outDir  = fullfile(here, '..', 'data', 'sim', dirName);

nSplit = round(cfg.n_per_class_snr * cfg.split_frac);
nTotal = sum(nSplit) * numel(cfg.classes) * numel(cfg.snrs);
Lgen   = cfg.L + 2 * cfg.margin;
keep   = cfg.margin + (1:cfg.L);

template = struct('file', "", 'row', 0, 'split', "", 'label', "", 'label_id', 0, ...
    'sublabel', "", 'snr_db', 0, 'measured_snr_db', NaN, ...
    'mod_index', NaN, 'deviation_hz', NaN, 'symbol_rate', NaN, 'sps', NaN, ...
    'tone_sep_hz', NaN, 'rolloff', NaN, 'noise_bw_hz', NaN, ...
    'fading', "none", 'n_paths', 1, 'max_delay_ms', NaN, 'k_factor_db', NaN, ...
    'doppler_hz', NaN, 'cfo_hz', NaN, 'pn_level_dbc', NaN, 'iq_amp_db', NaN, ...
    'iq_phase_deg', NaN, 'dc_mag', NaN, 'sro_ppm', NaN);
fields = fieldnames(template);
rows = repmat(template, nTotal, 1);
r = 0;

fprintf('Generating %d examples into %s\n', nTotal, outDir);
tStart = tic;

for s = 1:numel(cfg.splits)
    rng(cfg.seed + s);                         % independent seed per split
    n = nSplit(s);
    splitDir = fullfile(outDir, cfg.splits(s));
    if ~exist(splitDir, 'dir'), mkdir(splitDir); end

    for c = 1:numel(cfg.classes)
        cls = cfg.classes(c);
        for snr = cfg.snrs
            iq       = complex(zeros(n, cfg.L, 'single'));
            sublabel = cell(n, 1);
            snr_db   = repmat(snr, n, 1);
            relFile  = sprintf('%s/%s_snr%+03d.mat', cfg.splits(s), cls, snr);

            for i = 1:n
                [x, info] = make_signal(cls, Lgen, cfg.fs);
                [y, p, nz] = impair(x, cfg.fs, snr);
                y  = y(keep);
                nz = nz(keep);

                measured = 10 * log10(mean(abs(y - nz).^2) / mean(abs(nz).^2));
                y = y / sqrt(mean(abs(y).^2));
                iq(i, :) = single(y.');        % .' (not ') so phase isn't conjugated
                sublabel{i} = char(info.subclass);

                row = template;
                for f = 1:numel(fields)
                    name = fields{f};
                    if isfield(info, name), row.(name) = info.(name); end
                    if isfield(p, name),    row.(name) = p.(name);    end
                end
                row.file = string(relFile);  row.row = i;  row.split = cfg.splits(s);
                row.label = cls;  row.label_id = c - 1;  row.sublabel = info.subclass;
                row.snr_db = snr;  row.measured_snr_db = measured;
                r = r + 1;
                rows(r) = row;
            end

            label = char(cls);  label_id = int32(c - 1);  fs = cfg.fs; %#ok<NASGU>
            save(fullfile(outDir, relFile), 'iq', 'label', 'label_id', 'sublabel', ...
                 'snr_db', 'fs', '-v7');
        end
        fprintf('  %-5s %-5s done (%.0f s)\n', cfg.splits(s), cls, toc(tStart));
    end
end

T = struct2table(rows);
writetable(T, fullfile(outDir, 'manifest.csv'));

cfg.created = string(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss'));
cfg.matlab_release = string(version('-release'));
fid = fopen(fullfile(outDir, 'config.json'), 'w');
fprintf(fid, '%s', jsonencode(cfg, 'PrettyPrint', true));
fclose(fid);

err = T.measured_snr_db - T.snr_db;
fprintf('\nDone: %d examples in %.0f s\n', height(T), toc(tStart));
fprintf('SNR check (measured - nominal): mean %+.2f dB, mean |err| %.2f dB, max |err| %.2f dB\n', ...
        mean(err), mean(abs(err)), max(abs(err)));
end

function [x, info] = make_signal(cls, L, fs)
switch cls
    case "AM",    [x, info] = gen_am(L, fs);
    case "FM",    [x, info] = gen_fm(L, fs);
    case "FSK",   [x, info] = gen_fsk(L, fs, 'Order', pick([2 4]));
    case "PSK",   [x, info] = gen_psk(L, fs, 'Order', pick([2 4 8]));
    case "NOISE", [x, info] = gen_noise(L, fs);
end
end

function v = pick(values)
% Random element (avoids randsample, which needs the Statistics Toolbox).
v = values(randi(numel(values)));
end
