%PLOT_EXAMPLES Sanity-check plots for every signal class.
%   For AM, FM, 4FSK, QPSK and colored noise, plots three rows:
%     clean | impaired at 10 dB SNR | impaired at 0 dB SNR
%   Columns: spectrogram, Welch PSD, envelope + instantaneous frequency, I/Q.
%   Saves one PNG per class to ../figures/.
%
%   What you should see (clean row):
%     AM    - carrier spike at 0 Hz, sidebands to +/-3 kHz; envelope moves, freq flat;
%             I/Q is a line segment.
%     FM    - flat envelope, freq follows the message; I/Q is an arc.
%     FSK   - 4 parallel lines in the spectrogram; inst. freq steps between 4 levels.
%     PSK   - smooth hump in the PSD; I/Q (after matched filter) is 4 clusters.
%     NOISE - band-limited hump in the PSD, no structure anywhere.
%   Impaired rows: everything shifts by up to +/-500 Hz (tuning error) and the
%   I/Q plot spins into rings, since the offset rotates the phase over time.

clear; close all;
rng(42);

fs     = 12e3;
L      = 4096;
margin = 512;
Lgen   = L + 2 * margin;
keep   = margin + (1:L);
t_ms   = (0:L-1).' / fs * 1e3;

rowCfg = {"clean",           Inf, "none"
          "impaired, 10 dB", 10,  "hf"
          "impaired, 0 dB",  0,   "hf"};

makers = {@() gen_am(Lgen, fs)
          @() gen_fm(Lgen, fs)
          @() gen_fsk(Lgen, fs, 'Order', 4, 'SamplesPerSymbol', 60)
          @() gen_psk(Lgen, fs, 'Order', 4, 'SamplesPerSymbol', 16)
          @() gen_noise(Lgen, fs, 'Colored', 1)};

here   = fileparts(mfilename('fullpath'));
outDir = fullfile(here, '..', 'figures');
if ~exist(outDir, 'dir'), mkdir(outDir); end

for g = 1:numel(makers)
    [x, info] = makers{g}();

    fig = figure('Name', info.subclass, 'Position', [50 50 1500 850]);
    tl  = tiledlayout(size(rowCfg, 1), 4, 'TileSpacing', 'compact', 'Padding', 'compact');
    title(tl, sprintf('%s (%s)   fs = %.0f kHz, L = %d samples', ...
                      info.class, info.subclass, fs/1e3, L));

    for k = 1:size(rowCfg, 1)
        lbl = rowCfg{k, 1};
        y = impair(x, fs, rowCfg{k, 2}, 'Profile', rowCfg{k, 3});
        y = y(keep);
        y = y / sqrt(mean(abs(y).^2));

        % 1) Spectrogram
        ax = nexttile;
        [S, F, T] = spectrogram(y, hann(256), 192, 256, fs, 'centered');
        P = 10 * log10(abs(S).^2 + eps);
        imagesc(ax, T * 1e3, F / 1e3, P);
        axis(ax, 'xy');  clim(ax, max(P(:)) + [-50 0]);
        xlabel(ax, 'Time (ms)');  ylabel(ax, 'Frequency (kHz)');
        title(ax, lbl + ": spectrogram");

        % 2) Welch PSD
        ax = nexttile;
        [pw, f] = pwelch(y, hann(512), 256, 512, fs, 'centered');
        plot(ax, f / 1e3, 10 * log10(pw));  grid(ax, 'on');
        xlim(ax, [-fs/2 fs/2] / 1e3);
        xlabel(ax, 'Frequency (kHz)');  ylabel(ax, 'dB/Hz');
        title(ax, lbl + ": Welch PSD");

        % 3) Envelope and instantaneous frequency
        ax = nexttile;
        fi = [0; diff(unwrap(angle(y)))] * fs / (2*pi);
        yyaxis(ax, 'left');   plot(ax, t_ms, abs(y));
        ylim(ax, [0, max(2, 1.1 * max(abs(y)))]);  ylabel(ax, '|x|');
        yyaxis(ax, 'right');  plot(ax, t_ms, fi / 1e3);
        ylim(ax, [-fs/2 fs/2] / 1e3);  ylabel(ax, 'f_{inst} (kHz)');
        xlim(ax, [0 60]);  xlabel(ax, 'Time (ms)');
        title(ax, lbl + ": envelope / inst. freq");

        % 4) I/Q: PSK after matched filter at the best timing, others raw samples
        ax = nexttile;
        if isfield(info, 'rolloff')
            rrc = rcosdesign(info.rolloff, 10, info.sps, 'sqrt');
            z = conv(y, rrc, 'same');
            energy = arrayfun(@(o) mean(abs(z(o+1:info.sps:end)).^2), 0:info.sps-1);
            [~, best] = max(energy);
            z = z(best:info.sps:end);
            plot(ax, real(z), imag(z), '.', 'MarkerSize', 8);
            title(ax, lbl + ": symbols (matched filter)");
        else
            plot(ax, real(y), imag(y), '.', 'MarkerSize', 2);
            title(ax, lbl + ": I/Q");
        end
        axis(ax, 'equal');  grid(ax, 'on');  xlabel(ax, 'I');  ylabel(ax, 'Q');
    end

    outFile = fullfile(outDir, sprintf('%s_examples.png', lower(info.subclass)));
    exportgraphics(fig, outFile, 'Resolution', 150);
    fprintf('Saved %s\n', outFile);
end
