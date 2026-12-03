function [y, p, n] = impair(x, fs, snrDb, opts)
%IMPAIR Make a clean simulated signal look like a real HF recording.
%   [y, p, n] = IMPAIR(x, fs, snrDb) applies, in order (each with random
%   strength, some only some of the time):
%     1. Multipath fading  (Rician or Rayleigh, 2-3 paths, up to 2 ms)  70% of examples
%     2. Tuning error      (carrier frequency offset, +/-500 Hz)         always
%     3. Phase noise       (imperfect oscillator)                        80%
%     4. IQ imbalance      (up to +/-1 dB, +/-5 deg)                     80%
%     5. DC offset         (up to 5% of signal RMS)                      50%
%     6. Clock error       (sample-rate offset, +/-100 ppm)              always
%     7. White noise       at snrDb, measured on the signal              always (unless Inf)
%   y is the result, p records every setting (for manifest.csv), and n is
%   the noise that was added, so the true SNR can be checked after cropping.
%
%   Profile "none" skips steps 1-6 and only adds noise.
%   Pass a signal a few hundred samples longer than you need and crop the
%   middle afterwards: fading and resampling have start-up/edge effects.

arguments
    x (:,1) double
    fs (1,1) double {mustBePositive}
    snrDb (1,1) double                         % Inf = no noise
    opts.Profile (1,1) string {mustBeMember(opts.Profile, ["hf", "none"])} = "hf"
end

N = numel(x);
y = x;
p = struct('fading', "none", 'n_paths', 1, 'max_delay_ms', 0, 'k_factor_db', NaN, ...
           'doppler_hz', NaN, 'cfo_hz', 0, 'pn_level_dbc', NaN, 'iq_amp_db', 0, ...
           'iq_phase_deg', 0, 'dc_mag', 0, 'sro_ppm', 0, 'snr_db', snrDb);

if opts.Profile == "hf"
    % 1) Multipath fading (ionospheric echoes)
    if rand < 0.7
        nPaths  = randi([2 3]);
        delays  = [0, sort(0.2e-3 + 1.8e-3 * rand(1, nPaths - 1))];   % s
        gains   = [0, -3 - 9 * rand(1, nPaths - 1)];                   % dB
        doppler = 0.1 + 1.9 * rand;                                    % Hz
        common  = {'SampleRate', fs, 'PathDelays', delays, 'AveragePathGains', gains, ...
                   'MaximumDopplerShift', doppler, 'NormalizePathGains', true};
        if rand < 0.5
            kDb = 10 * rand;
            ch = comm.RicianChannel(common{:}, 'KFactor', 10^(kDb / 10));
            p.fading = "rician";  p.k_factor_db = kDb;
        else
            ch = comm.RayleighChannel(common{:});
            p.fading = "rayleigh";
        end
        y = ch(y);
        p.n_paths = nPaths;  p.max_delay_ms = delays(end) * 1e3;  p.doppler_hz = doppler;
    end

    % 2) Carrier frequency offset (receiver tuned slightly off)
    p.cfo_hz = -500 + 1000 * rand;
    pfo = comm.PhaseFrequencyOffset('FrequencyOffset', p.cfo_hz, 'SampleRate', fs);
    y = pfo(y);

    % 3) Phase noise (dBc/Hz at 100 Hz and 1 kHz offsets)
    if rand < 0.8
        lvl = -70 - 20 * rand;
        pn = comm.PhaseNoise('Level', [lvl, lvl - 20], 'FrequencyOffset', [100 1000], ...
                             'SampleRate', fs);
        y = pn(y);
        p.pn_level_dbc = lvl;
    end

    % 4) IQ imbalance (mismatched I and Q paths in the receiver)
    if rand < 0.8
        p.iq_amp_db    = 2 * rand - 1;
        p.iq_phase_deg = 10 * rand - 5;
        y = iqimbal(y, p.iq_amp_db, p.iq_phase_deg);
    end

    % 5) DC offset (LO leakage shows up as a spike at 0 Hz)
    if rand < 0.5
        p.dc_mag = 0.05 * rand;
        y = y + p.dc_mag * sqrt(mean(abs(y).^2)) * exp(1j * 2*pi * rand);
    end

    % 6) Sample-rate offset (ADC clock slightly off)
    p.sro_ppm = 200 * rand - 100;
    t = (0:N-1).';
    y = interp1(t, y, t * (1 + p.sro_ppm * 1e-6), 'spline', 'extrap');
end

% 7) White noise at the requested SNR
if isfinite(snrDb)
    noisePower = mean(abs(y).^2) / 10^(snrDb / 10);
    n = sqrt(noisePower / 2) * (randn(N, 1) + 1j * randn(N, 1));
else
    n = zeros(N, 1);
end
y = y + n;
end
