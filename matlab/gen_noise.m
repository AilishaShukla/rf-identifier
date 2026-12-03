function [x, info] = gen_noise(L, fs, opts)
%GEN_NOISE Noise-only example: white, or band-limited ("colored").
%   [x, info] = GEN_NOISE(L, fs) returns L-by-1 unit-RMS complex noise.
%   Colored noise mimics a real receiver whose passband is not flat: white
%   noise is filtered to a random band of 1 kHz up to 90% of fs.
%
%   Options:
%     Colored  true/false; default random (50/50)

arguments
    L (1,1) double {mustBeInteger, mustBePositive} = 4096
    fs (1,1) double {mustBePositive} = 12e3
    opts.Colored (1,1) double = NaN
end

colored = opts.Colored;
if isnan(colored)
    colored = rand < 0.5;
end

nTaps = 128;
w = (randn(L + nTaps, 1) + 1j * randn(L + nTaps, 1)) / sqrt(2);
bw = NaN;

if colored
    bw = 1e3 + (0.9 * fs - 1e3) * rand;        % occupied bandwidth, Hz
    fc = (rand - 0.5) * (fs - bw);             % centre, keeps band inside +/- fs/2
    h  = fir1(nTaps, bw / fs) .* exp(1j * 2*pi * fc / fs * (0:nTaps));
    w  = filter(h, 1, w);
end

x = w(nTaps + 1 : end);                        % drop filter start-up
x = x / sqrt(mean(abs(x).^2));

info = struct('class', "NOISE", 'subclass', "NOISE", 'fs', fs, ...
              'colored', logical(colored), 'noise_bw_hz', bw);
end
