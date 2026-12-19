function [y, out] = autotune(x, fs, P)
% Pitch-correct audio x and return measurements for the plot.
% P holds the settings: retuneMs, smoothMs, hyst, root (0 = C), scale, transpose, octave

N = 1024;      % frame length (23 ms)
hop = 512;     % time between frames (11.6 ms)

% How far each filter moves toward its input every frame (bigger = faster)
alphaSmooth = 1 - exp(-(hop/fs) / (P.smoothMs/1000));
alphaRetune = 1 - exp(-(hop/fs) / (P.retuneMs/1000));

% Sensor: measure the pitch of each frame
[f0, voiced] = detectPitch(x, fs, N, hop);
d = hz2note(f0);
d = medfilt1(d, 5, 'omitnan', 'truncate');
d(~voiced) = NaN;

% Smooth out jitter in the measured pitch
dS = lowpass1(d, alphaSmooth, voiced, NaN);

% Reference: the nearest note in the key
allowed = allowedNotes(P.root, P.scale);
target = pickTarget(dS, voiced, allowed, P.hyst) + P.transpose;

% Controller: how far off we are, eased in over the retune time
c = target - dS;
cF = lowpass1(c, alphaRetune, voiced, 0);
cF(~voiced) = 0;

% Actuator: shift the audio by that amount
shift = cF + 12*P.octave;    % octave is added directly, not eased in
%y = shiftAudio(x, shift, N, hop); % older shifter w/ grainy output
y = psolaShift(x, f0, shift, fs, N, hop);

% Measure the output pitch to see how well it worked
[f0Out, vOut] = detectPitch(y, fs, N, hop);
outNote = hz2note(f0Out);
outNote(~vOut) = NaN;

err = outNote - (target + 12*P.octave);
out.t = ((0:numel(d)-1)' * hop + N/2) / fs;
out.d = d;
out.dS = dS;
out.target = target;
out.voiced = voiced;
out.outNote = outNote;
out.allowed = allowed;
out.rmsCents = 100 * sqrt(mean(err(isfinite(err)).^2));
end
