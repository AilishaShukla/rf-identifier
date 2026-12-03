function [x, info] = gen_fm(L, fs, opts)
%GEN_FM Complex-baseband narrowband FM.
%   [x, info] = GEN_FM(L, fs) returns an L-by-1 constant-envelope signal:
%       x(t) = exp(j * (2*pi*Fdev * integral(m) + phi0))
%   Narrowband FM (NBFM) is used because broadcast FM (about 200 kHz wide)
%   does not fit in the 12 kHz KiwiSDR band.
%
%   Options:
%     Deviation  peak frequency deviation in Hz; default random in [1.5, 3] kHz
%     Message    L-by-1 message in [-1, 1]; default from gen_message

arguments
    L (1,1) double {mustBeInteger, mustBePositive} = 4096
    fs (1,1) double {mustBePositive} = 12e3
    opts.Deviation (1,1) double = NaN
    opts.Message (:,1) double = []
end

fdev = opts.Deviation;
if isnan(fdev)
    fdev = 1.5e3 + 1.5e3 * rand;
end

m = opts.Message;
if isempty(m)
    m = gen_message(L, fs);
elseif numel(m) ~= L
    error('gen_fm:badMessage', 'Message must have L samples.');
end

% Carson's rule: the bandwidth must fit inside the sample rate.
fmax = 3000;                                   % top of the message band
carsonBW = 2 * (fdev + fmax);
if carsonBW > fs
    warning('gen_fm:wideband', ...
        'Carson bandwidth %.1f kHz exceeds fs = %.1f kHz; spectrum will alias.', ...
        carsonBW/1e3, fs/1e3);
end

phi0 = 2*pi * rand;
phase = 2*pi * fdev * cumsum(m) / fs + phi0;
x = exp(1j * phase);                           % already unit RMS

info = struct('class', "FM", 'subclass', "FM", 'fs', fs, 'deviation_hz', fdev, ...
              'carson_bw_hz', carsonBW, 'phase0', phi0);
end
