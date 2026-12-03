function m = gen_message(L, fs, opts)
%GEN_MESSAGE Random audio-like message signal, zero mean, peak |m| = 1.
%   m = GEN_MESSAGE(L, fs) returns an L-by-1 real message sampled at fs.
%   Type "tones" sums 1-3 random tones; "noise" is band-limited white noise;
%   "mixed" (default) picks one of the two at random.

arguments
    L (1,1) double {mustBeInteger, mustBePositive}
    fs (1,1) double {mustBePositive}
    opts.Type (1,1) string {mustBeMember(opts.Type, ["tones", "noise", "mixed"])} = "mixed"
    opts.Band (1,2) double {mustBeNonnegative} = [300 3000]   % Hz, voice band
end

if opts.Band(2) > fs/2 || opts.Band(1) >= opts.Band(2)
    error('gen_message:badBand', 'Band must satisfy 0 <= low < high <= fs/2.');
end

type = opts.Type;
if type == "mixed"
    choices = ["tones", "noise"];
    type = choices(randi(2));
end

t = (0:L-1).' / fs;

switch type
    case "tones"
        nTones = randi([1 3]);
        f  = opts.Band(1) + diff(opts.Band) * rand(1, nTones);
        a  = 0.5 + 0.5 * rand(1, nTones);
        ph = 2*pi * rand(1, nTones);
        m  = sum(a .* sin(2*pi * t * f + ph), 2);

    case "noise"
        % Band-limit white noise with an FFT mask (no toolbox needed).
        N = 2^nextpow2(L);
        X = fft(randn(N, 1));
        f = (0:N-1).' * fs / N;
        f(f >= fs/2) = f(f >= fs/2) - fs;          % two-sided frequency axis
        mask = abs(f) >= opts.Band(1) & abs(f) <= opts.Band(2);
        m = real(ifft(X .* mask));
        m = m(1:L);
end

m = m - mean(m);
m = m / max(abs(m));
end
