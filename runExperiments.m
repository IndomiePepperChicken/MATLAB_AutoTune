%% Experiments: change one setting at a time and measure the results.
clear; close all; clc
fs = 44100; N = 1024; hop = 512;
P0 = struct('retuneMs', 50, 'smoothMs', 20, 'hyst', 0.1, 'root', 0, 'scale', 'Major', 'transpose', 0, 'octave', 0);

%% 1. Retune time: error, settling time, and how much vibrato survives
taus = [0 10 25 50 100 200];
xStep = makeTestSignal('step', fs);       % note changes at t = 1 s
xVib = makeTestSignal('vibrato', fs);
rmsErr = zeros(size(taus));
settle = zeros(size(taus));
kept = zeros(size(taus));

for i = 1:numel(taus)
    P = P0; P.retuneMs = taus(i); P.smoothMs = 0;   % smoothing off, to test the retune filter alone

    [~, o] = autotune(xStep, fs, P);
    rmsErr(i) = o.rmsCents;
    e = abs(o.outNote - o.target);
    last = find(o.t > 1 & isfinite(e) & e >= 0.05, 1, 'last');   % last frame more than 5 cents off
    settle(i) = 0;
    if ~isempty(last), settle(i) = 1000 * (o.t(last) - 1); end

    [~, o] = autotune(xVib, fs, P);
    kept(i) = 100 * std(o.outNote, 'omitnan') / std(o.d, 'omitnan');
end

figure
subplot(3,1,1); plot(taus, rmsErr, 'o-', 'LineWidth', 1.5); ylabel('RMS error (cents)')
subplot(3,1,2); plot(taus, settle, 'o-', taus, 4*taus, 'k--', 'LineWidth', 1.5)
ylabel('Settling (ms)'); legend('Measured (5-cent band)', '4\tau', 'Location', 'northwest')
subplot(3,1,3); plot(taus, kept, 'o-', 'LineWidth', 1.5); ylabel('Vibrato kept (%)')
xlabel('Retune time \tau (ms)')
disp(table(taus', rmsErr', settle', kept', 'VariableNames', {'tau_ms', 'rms_cents', 'settle_ms', 'vibrato_pct'}))

%% 2. Noise: detection accuracy and error, with and without smoothing
levels = [0 0.05 0.1 0.2 0.4 0.8];
[x, tn] = makeTestSignal('singer', fs);
K = floor((numel(tn) - N)/hop) + 1;
frameCenters = (0:K-1)' * hop + N/2;   % sample at the middle of each frame
truth = tn(frameCenters);
isV = isfinite(truth);
smooths = [0 30];
detOK = zeros(1, numel(levels));
err = zeros(numel(smooths), numel(levels));

for s = 1:numel(smooths)
    for j = 1:numel(levels)
        rng(0);
        xn = x + levels(j) * sqrt(mean(x.^2)) * randn(size(x));
        P = P0; P.retuneMs = 25; P.smoothMs = smooths(s);
        [~, o] = autotune(xn, fs, P);
        if s == 1   % the raw detected pitch doesn't depend on smoothing, so record it once
            detOK(j) = 100 * mean(abs(o.d(isV) - truth(isV)) < 0.5);   % within half a semitone
        end
        err(s, j) = o.rmsCents;
    end
end

figure
subplot(2,1,1); plot(levels, detOK, 'o-', 'LineWidth', 1.5); ylabel('Frames detected correctly (%)')
subplot(2,1,2); plot(levels, err', 'o-', 'LineWidth', 1.5); ylabel('RMS error (cents)')
legend('No smoothing', 'Smoothing 30 ms'); xlabel('Added noise level (noise RMS / signal RMS)')

%% 3. Hysteresis: how often the target flickers on a noisy glide
[x, ~] = makeTestSignal('sweep', fs);
rng(0);
xn = x + 0.2 * sqrt(mean(x.^2)) * randn(size(x));
for h = [0 0.1 0.2 0.3]
    P = P0; P.hyst = h;
    [~, o] = autotune(xn, fs, P);
    tg = o.target(isfinite(o.target));
    fprintf('Hysteresis %.1f: %d target changes (ideal about 4)\n', h, sum(diff(tg) ~= 0));
end
