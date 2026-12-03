function [x, info] = gen_am(L, fs, opts)
%GEN_AM Complex-baseband double-sideband AM with carrier.
%   [x, info] = GEN_AM(L, fs) returns an L-by-1 complex signal at unit RMS:
%       x(t) = (1 + mu * m(t)) * exp(j*phi0)
%   The carrier sits at 0 Hz. Frequency offset and other impairments are
%   added later by the impairment chain, not here.
%
%   Options:
%     ModIndex  modulation index mu in (0, 1]; default random in [0.3, 0.9]
%     Message   L-by-1 message in [-1, 1]; default from gen_message

arguments
    L (1,1) double {mustBeInteger, mustBePositive} = 4096
    fs (1,1) double {mustBePositive} = 12e3
    opts.ModIndex (1,1) double = NaN
    opts.Message (:,1) double = []
end

mu = opts.ModIndex;
if isnan(mu)
    mu = 0.3 + 0.6 * rand;
end
if mu <= 0 || mu > 1
    error('gen_am:badIndex', 'ModIndex must be in (0, 1] to avoid overmodulation.');
end

m = opts.Message;
if isempty(m)
    m = gen_message(L, fs);
elseif numel(m) ~= L
    error('gen_am:badMessage', 'Message must have L samples.');
end

phi0 = 2*pi * rand;
x = (1 + mu * m) .* exp(1j * phi0);
x = x / sqrt(mean(abs(x).^2));                 % unit RMS

info = struct('class', "AM", 'subclass', "AM", 'fs', fs, 'mod_index', mu, 'phase0', phi0);
end
