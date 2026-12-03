function [x, info] = gen_psk(L, fs, opts)
%GEN_PSK Complex-baseband M-PSK with root-raised-cosine pulse shaping.
%   [x, info] = GEN_PSK(L, fs) returns an L-by-1 unit-RMS BPSK, QPSK or 8PSK
%   signal. The filter start-up is discarded and symbol timing is random.
%
%   Options:
%     Order             2, 4 or 8 (default 4)
%     SamplesPerSymbol  default random (log-uniform) in [8, 384], i.e. 31.25-1500 baud
%                       (PSK31 = 31.25 baud = 384 samples/symbol at 12 kHz)
%     Rolloff           RRC roll-off; default random in [0.2, 0.5]

arguments
    L (1,1) double {mustBeInteger, mustBePositive} = 4096
    fs (1,1) double {mustBePositive} = 12e3
    opts.Order (1,1) double {mustBeMember(opts.Order, [2 4 8])} = 4
    opts.SamplesPerSymbol (1,1) double = NaN
    opts.Rolloff (1,1) double = NaN
end

M = opts.Order;
span = 10;                                     % RRC length in symbols

sps = opts.SamplesPerSymbol;
if isnan(sps)
    sps = round(exp(log(8) + rand * (log(384) - log(8))));
end
beta = opts.Rolloff;
if isnan(beta)
    beta = 0.2 + 0.3 * rand;
end

nSym = ceil(L / sps) + 2*span + 2;
data = randi([0 M-1], nSym, 1);
sym  = pskmod(data, M, 2*pi*rand);             % random constellation rotation

rrc = rcosdesign(beta, span, sps, 'sqrt');
tx  = upfirdn(sym, rrc, sps);

start = span * sps + randi([0 sps-1]);         % skip filter ramp-up, random timing
x = tx(start + (1:L));
x = x / sqrt(mean(abs(x).^2));

switch M
    case 2, name = "BPSK";
    case 4, name = "QPSK";
    case 8, name = "8PSK";
end
info = struct('class', "PSK", 'subclass', name, 'fs', fs, ...
              'sps', sps, 'symbol_rate', fs / sps, 'rolloff', beta);
end
