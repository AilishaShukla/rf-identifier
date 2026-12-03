function [x, info] = gen_fsk(L, fs, opts)
%GEN_FSK Complex-baseband continuous-phase FSK (2 or 4 tones).
%   [x, info] = GEN_FSK(L, fs) returns an L-by-1 unit-RMS signal with tones
%   centred on 0 Hz. Symbol timing starts at a random point so examples
%   don't all begin on a symbol boundary.
%
%   Options:
%     Order             2 or 4 (default 2)
%     SamplesPerSymbol  default random (log-uniform) in [10, 240], i.e. 50-1200 baud
%     ModIndex          tone spacing / symbol rate; default random in [0.5, 4]
%                       (amateur radio teletype (RTTY): 170 Hz at 45.45 baud, about 3.7)

arguments
    L (1,1) double {mustBeInteger, mustBePositive} = 4096
    fs (1,1) double {mustBePositive} = 12e3
    opts.Order (1,1) double {mustBeMember(opts.Order, [2 4])} = 2
    opts.SamplesPerSymbol (1,1) double = NaN
    opts.ModIndex (1,1) double = NaN
end

M = opts.Order;

sps = opts.SamplesPerSymbol;
if isnan(sps)
    sps = round(exp(log(10) + rand * (log(240) - log(10))));
end
Rs = fs / sps;

% Keep all M tones inside 80% of the band.
hMax = min(4, 0.8 * fs / (M * Rs));
h = opts.ModIndex;
if isnan(h)
    h = 0.5 + (hMax - 0.5) * rand;
end
sep = h * Rs;
if M * sep > fs
    error('gen_fsk:tooWide', 'M * tone spacing (%.0f Hz) exceeds fs.', M * sep);
end

nSym = ceil(L / sps) + 2;
data = randi([0 M-1], nSym, 1);
xFull = fskmod(data, M, sep, sps, fs, 'cont');

offset = randi([0 sps-1]);                     % random symbol timing
x = xFull(offset + (1:L));
x = x / sqrt(mean(abs(x).^2));

info = struct('class', "FSK", 'subclass', M + "FSK", 'fs', fs, ...
              'sps', sps, 'symbol_rate', Rs, 'mod_index', h, 'tone_sep_hz', sep);
end
