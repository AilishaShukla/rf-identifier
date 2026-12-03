%PLOT_EXAMPLES Sanity-check plots for the signal generators (milestone 1).
%   Generates one AM and one FM example, clean and at 10 dB and 0 dB SNR,
%   and plots spectrogram, Welch PSD, envelope and instantaneous frequency,
%   and the I/Q scatter. Saves PNGs to ../figures/.
%   Needs: Signal Processing Toolbox (spectrogram, pwelch, hann).
%
%   What you should see:
%     AM - carrier spike at 0 Hz with sidebands up to +/-3 kHz; envelope
%          follows the message; inst. freq ~ 0; I/Q is a line through 0.
%     FM - no carrier spike, spread over about +/-(Fdev + 3 kHz); flat
%          envelope; inst. freq follows the message; I/Q is a circle.

clear; close all;
rng(42);                                       % reproducible

fs   = 12e3;                                   % matches KiwiSDR I/Q
L    = 4096;                                   % about 0.34 s per example
snrs = [Inf 10 0];

here   = fileparts(mfilename('fullpath'));
outDir = fullfile(here, '..', 'figures');
if ~exist(outDir, 'dir'), mkdir(outDir); end

gens = {@gen_am, @gen_fm};
t_ms = (0:L-1).' / fs * 1e3;

for g = 1:numel(gens)
    [x, info] = gens{g}(L, fs);

    fig = figure('Name', info.class, 'Position', [100 100 1500 850]);
    tl  = tiledlayout(numel(snrs), 4, 'TileSpacing', 'compact');
    title(tl, sprintf('%s  (fs = %.0f kHz, L = %d samples)', info.class, fs/1e3, L));

    for k = 1:numel(snrs)
        if isinf(snrs(k))
            y = x;  lbl = 'clean';
        else
            y = add_noise(x, snrs(k));  lbl = sprintf('%d dB', snrs(k));
        end

        % 1) Spectrogram (STFT)
        nexttile;
        spectrogram(y, hann(256), 192, 256, fs, 'centered', 'yaxis');
        title([lbl ': spectrogram']);

        % 2) Welch PSD
        nexttile;
        [p, f] = pwelch(y, hann(512), 256, 512, fs, 'centered');
        plot(f/1e3, 10*log10(p)); grid on;
        xlabel('Frequency (kHz)'); ylabel('dB/Hz'); title([lbl ': Welch PSD']);

        % 3) Envelope and instantaneous frequency
        nexttile;
        fi = [0; diff(unwrap(angle(y)))] * fs / (2*pi);
        yyaxis left;  plot(t_ms, abs(y));   ylabel('|x|');
        yyaxis right; plot(t_ms, fi/1e3);   ylabel('f_{inst} (kHz)');
        xlim([0 30]); xlabel('Time (ms)'); title([lbl ': envelope / inst. freq']);

        % 4) I/Q scatter
        nexttile;
        plot(real(y), imag(y), '.', 'MarkerSize', 2);
        axis equal; grid on; xlabel('I'); ylabel('Q'); title([lbl ': I/Q']);
    end

    outFile = fullfile(outDir, sprintf('%s_examples.png', lower(info.class)));
    exportgraphics(fig, outFile, 'Resolution', 150);
    fprintf('Saved %s\n', outFile);
    disp(info);
end
