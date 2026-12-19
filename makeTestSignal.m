function [x, trueNote] = makeTestSignal(name, fs)
% Fake voice signals with a known pitch, for testing.
% trueNote is the pitch at every sample (NaN where silent).

breathIdx = [];

switch name
    case 'tone'
        note = 57 * ones(round(2*fs), 1);                 % steady A3 (220 Hz)
    case 'step'
        note = [57.3 * ones(fs, 1); 59.7 * ones(fs, 1)];  % two slightly off-key notes, switching at 1 s
    case 'vibrato'
        note = 57.3 + 0.4*sin(2*pi*5.5*timeAxis(3, fs));  % 5.5 Hz vibrato
    case 'sweep'
        note = linspace(55, 62, round(4*fs))';            % slow glide upward
    case 'singer'
        melody = [57 59 60 62 64 62 60] + [0.35 -0.3 0.2 -0.4 0.3 0.25 -0.35];
        gaps = [0.08 0.08 0.2 0.08 0.08 0.08 0.08];
        note = [];
        for i = 1:numel(melody)
            tt = timeAxis(0.5, fs);
            note = [note; melody(i) + 0.25*sin(2*pi*5.5*tt) + 0.15*sin(2*pi*0.7*tt)]; 
            if i == 3, breathIdx = numel(note) + (1:round(gaps(i)*fs))'; end
            note = [note; nan(round(gaps(i)*fs), 1)];
        end
    otherwise
        error('Unknown test signal: %s', name);
end

f = 440 * 2.^((note - 69)/12);
f(isnan(f)) = 0;
phase = 2*pi*cumsum(f)/fs;

x = zeros(size(phase));
for h = 1:6
    x = x + 0.7^(h-1) * sin(h*phase);    % add overtones so it sounds more like a voice
end
env = movmean(double(isfinite(note)), round(0.01*fs));
x = 0.5 * x .* env / max(abs(x));
x(breathIdx) = 0.03 * randn(numel(breathIdx), 1);   % noise with no pitch

trueNote = note;
end

function tt = timeAxis(sec, fs)
tt = (0:round(sec*fs)-1)' / fs;
end
