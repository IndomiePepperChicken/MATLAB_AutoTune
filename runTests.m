%% Tests for each block. Run one section at a time (Ctrl+Enter).
clear; close all; clc
fs = 44100; N = 1024; hop = 512; Thop = hop/fs;

%% 1. Test signals: plot the pitch of each one
names = {'tone', 'step', 'vibrato', 'sweep', 'singer'};
figure
for i = 1:numel(names)
    [~, tn] = makeTestSignal(names{i}, fs);
    subplot(numel(names), 1, i)
    plot((0:numel(tn)-1)/fs, tn, 'LineWidth', 1.5)
    title(names{i}); ylabel('note')
end
xlabel('Time (s)')
% sound(makeTestSignal('singer', fs), fs)   % uncomment to hear the singer clip

%% 2. Pitch detector: under 5 cents off on clean tones, no pitch found in noise or silence
for name = {'tone', 'sweep'}
    [x, tn] = makeTestSignal(name{1}, fs);
    [f0, v] = detectPitch(x, fs, N, hop);
    frameCenters = (0:numel(f0)-1)' * hop + N/2;   % sample at the middle of each frame
    e = 100 * (hz2note(f0) - tn(frameCenters));
    fprintf('%-6s mean |error| = %.2f cents (pass < 5)\n', name{1}, mean(abs(e(v))));
end
[~, vNoise] = detectPitch(0.1*randn(2*fs, 1), fs, N, hop);
[~, vSilence] = detectPitch(zeros(fs, 1), fs, N, hop);
fprintf('Voiced frames in pure noise: %.0f%%, in silence: %.0f%% (pass = 0)\n', ...
    100*mean(vNoise), 100*mean(vSilence));

%% 3. Target picker: steps up cleanly on a slow glide, without flickering
[~, tn] = makeTestSignal('sweep', fs);
K = floor((numel(tn) - N)/hop) + 1;
frameCenters = (0:K-1)' * hop + N/2;           % sample at the middle of each frame
d = tn(frameCenters) + 0.05*randn(K, 1);       % add 5 cents of random jitter
v = true(size(d));
figure; hold on
plot(d, 'Color', [0.7 0.7 0.7])
for h = [0 0.2]
    tgt = pickTarget(d, v, allowedNotes(0, 'Major'), h);
    plot(tgt, 'LineWidth', 1.5)
    fprintf('Hysteresis %.1f: %d note changes (ideal %d)\n', h, sum(diff(tgt) ~= 0), numel(unique(tgt)) - 1);
end
legend('Sweep', 'Target, hysteresis 0', 'Target, hysteresis 0.2'); xlabel('Frame'); ylabel('Note')
hold off

%% 4. Retune filter: settles in about 4 times the retune time
figure; hold on
for tauMs = [10 25 50 100]
    a = 1 - exp(-Thop / (tauMs/1000));
    yStep = lowpass1(ones(200, 1), a, true(200, 1), 0);
    k = find(abs(yStep - 1) > 0.02, 1, 'last') + 1;
    fprintf('tau = %3d ms: settling %4.0f ms, predicted 4*tau = %3.0f ms\n', tauMs, k*Thop*1000, 4*tauMs);
    plot((1:200)*Thop*1000, yStep, 'LineWidth', 1.5)
end
xlim([0 500]); xlabel('Time (ms)'); ylabel('Applied correction (fraction of step)')
legend('\tau = 10 ms', '\tau = 25 ms', '\tau = 50 ms', '\tau = 100 ms'); hold off

%% 5. Pitch shifters: the output pitch matches the shift we asked for
[x, ~] = makeTestSignal('tone', fs);              % steady note 57 (A3)
K = floor((numel(x) - N)/hop) + 1;
mid = (5:K-5)';                                    % skip the edges
[f0x, ~] = detectPitch(x, fs, N, hop);             
ramp = linspace(0, 2, K)';
shifters = {'shiftAudio', 'psolaShift'};

figure
for m = 1:numel(shifters)
    % Constant +1 semitone
    if m == 1
        y = shiftAudio(x, ones(K, 1), N, hop);
    else
        y = psolaShift(x, f0x, ones(K, 1), fs, N, hop);
    end
    [f0y, vy] = detectPitch(y, fs, N, hop);
    got = hz2note(f0y) - 57;
    fprintf('%-10s constant +1 semitone: measured %+.3f semitones (pass within 0.05)\n', ...
        shifters{m}, median(got(mid(vy(mid)))));

    % Ramp from 0 to +2 semitones
    if m == 1
        y = shiftAudio(x, ramp, N, hop);
    else
        y = psolaShift(x, f0x, ramp, fs, N, hop);
    end
    [f0y, vy] = detectPitch(y, fs, N, hop);
    got = hz2note(f0y) - 57;
    ok = mid(vy(mid));
    fprintf('%-10s ramp 0 to +2 semitones: mean |error| = %.1f cents\n', ...
        shifters{m}, 100*mean(abs(got(ok) - ramp(ok))));

    subplot(2, 1, m)
    plot(ramp, 'k--'); hold on; plot(got, 'r'); hold off
    title(shifters{m}); ylabel('Semitones')
    legend('Requested shift', 'Measured shift', 'Location', 'northwest')
end
xlabel('Frame')
% sound(y, fs)   % uncomment to hear the psolaShift ramp

%% 6. Full system: corrected pitch follows the target
[x, ~] = makeTestSignal('singer', fs);
P = struct('retuneMs', 0, 'smoothMs', 20, 'hyst', 0.1, 'root', 0, 'scale', 'Major', 'transpose', 0, 'octave', 0);
[y, out] = autotune(x, fs, P);
before = out.d - out.target;
fprintf('Singer clip: RMS error before %.1f cents, after %.1f cents\n', ...
    100*sqrt(mean(before(isfinite(before)).^2)), out.rmsCents);
figure; plotPitch(gca, out)
% sound(x, fs); pause(numel(x)/fs + 0.5); sound(y, fs)   % uncomment to hear before and after
