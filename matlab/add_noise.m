function [y, noisePower] = add_noise(x, snrDb)
%ADD_NOISE Add white Gaussian noise at a given SNR (measured on x).
%   [y, noisePower] = ADD_NOISE(x, snrDb). Complex x gets circular complex
%   noise; real x gets real noise. No toolbox needed (same as awgn(x, snr, 'measured')).

signalPower = mean(abs(x(:)).^2);
noisePower  = signalPower / 10^(snrDb / 10);

if isreal(x)
    n = sqrt(noisePower) * randn(size(x));
else
    n = sqrt(noisePower / 2) * (randn(size(x)) + 1j * randn(size(x)));
end
y = x + n;
end
