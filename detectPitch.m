function [f0, voiced] = detectPitch(x, fs, N, hop)
% Find the pitch of each frame by checking how well it lines up with a
% delayed copy of itself (autocorrelation).
% f0 is NaN where there is no clear pitch (silence, noise, consonants).

lags = (floor(fs/1000) : ceil(fs/85))';   % delays to try: 85 Hz to 1000 Hz
K = floor((numel(x) - N) / hop) + 1;
f0 = nan(K, 1);
conf = zeros(K, 1);
level = zeros(K, 1);

for k = 1:K
    seg = x((k-1)*hop + (1:N));
    seg = seg(:) - mean(seg);
    level(k) = sqrt(mean(seg.^2));

    % Autocorrelation, done quickly with the FFT
    spectrum = fft(seg, 2*N);           % pad with zeros so the end doesn't wrap around to the start
    power = abs(spectrum).^2;
    r = real(ifft(power));              % how well the frame matches itself at each delay

    % Scale each match to a score from -1 to 1
    energy = cumsum(seg.^2);                  % frame's energy
    earlyEnergy = energy(N - lags);           % energy before the delay
    lateEnergy  = energy(N) - energy(lags);   % energy after the delay
    nccf = r(lags+1) ./ sqrt(earlyEnergy .* lateEnergy + eps);

    % Take the first peak that is almost as strong as the best one,
    % so we don't land an octave too low
    best = max(nccf);
    i = [];
    for j = 2:numel(lags)-1
        isPeak = nccf(j) >= nccf(j-1) && nccf(j) >= nccf(j+1);
        if isPeak && nccf(j) >= 0.9*best
            i = j;
            break
        end
    end
    if isempty(i), continue; end

    % Fit a parabola through the peak to get a more precise delay
    a = nccf(i-1); b = nccf(i); c = nccf(i+1);
    den = a - 2*b + c;
    delta = 0;
    if den < 0, delta = 0.5 * (a - c) / den; end

    f0(k) = fs / (lags(i) + delta);
    conf(k) = b;
end

voiced = conf > 0.5 & level > 0.05 * max(level);
f0(~voiced) = NaN;
end
