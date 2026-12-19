function AutoTuneApp()
% Auto-tune app: pick a clip, adjust the settings, then listen to and save the result.

fs = 44100;
synth = {'singer', 'step', 'vibrato', 'sweep', 'tone'};
clipNames = synth;
clipData = synth;
files = dir(fullfile(fileparts(mfilename('fullpath')), 'clips', '*.*'));
files = files(~[files.isdir]);
for i = 1:numel(files)
    clipNames{end+1} = files(i).name;
    clipData{end+1} = fullfile(files(i).folder, files(i).name); 
end

x = []; xn = []; y = []; player = [];

% Controls on the left, pitch plot on the right
fig = uifigure('Name', 'Auto-Tune', 'Position', [100 100 1200 650], ...
    'CloseRequestFcn', @(~,~) closeApp());
g = uigridlayout(fig, [1 2], 'ColumnWidth', {300, '1x'});
c = uigridlayout(g, [24 1], 'RowHeight', repmat({'fit'}, 1, 24), 'RowSpacing', 4);

uilabel(c, 'Text', 'Clip', 'FontWeight', 'bold');
ddClip = uidropdown(c, 'Items', clipNames, 'ItemsData', clipData, ...
    'ValueChangedFcn', @(~,~) loadClip());
uibutton(c, 'Text', 'Load audio file...', 'ButtonPushedFcn', @(~,~) browse());

[lRetune, sRetune] = addSlider([0 200], 50);
[lSmooth, sSmooth] = addSlider([0 100], 20);
[lHyst, sHyst] = addSlider([0 0.3], 0.1);

uilabel(c, 'Text', 'Key and scale');
ddKey = uidropdown(c, 'Items', {'C','C#','D','D#','E','F','F#','G','G#','A','A#','B'}, ...
    'Value', 'C', 'ValueChangedFcn', @(~,~) reprocess());
ddScale = uidropdown(c, 'Items', {'Major', 'Minor', 'Pentatonic', 'Chromatic'}, ...
    'Value', 'Major', 'ValueChangedFcn', @(~,~) reprocess());

[lTrans, sTrans] = addSlider([-12 12], 0);
uilabel(c, 'Text', 'Octave');
ddOctave = uidropdown(c, 'Items', {'-2', '-1', '0', '+1', '+2'}, 'ItemsData', [-2 -1 0 1 2], ...
    'Value', 0, 'ValueChangedFcn', @(~,~) reprocess());
[lNoise, sNoise] = addSlider([0 1], 0);

uibutton(c, 'Text', 'Play original', 'ButtonPushedFcn', @(~,~) playAudio('original'));
uibutton(c, 'Text', 'Play corrected', 'ButtonPushedFcn', @(~,~) playAudio('corrected'));
uibutton(c, 'Text', 'Stop', 'ButtonPushedFcn', @(~,~) stopAudio());
uibutton(c, 'Text', 'Save audio (.wav)', 'ButtonPushedFcn', @(~,~) saveAudio());
status = uilabel(c, 'Text', '', 'WordWrap', 'on');

ax = uiaxes(g);

loadClip();

function [l, s] = addSlider(lims, val)
    l = uilabel(c);
    s = uislider(c, 'Limits', lims, 'Value', val, 'ValueChangedFcn', @(~,~) reprocess());
end

function loadClip()
    v = ddClip.Value;
    if any(strcmp(v, synth))
        x = makeTestSignal(v, fs);
    else
        [x, fsIn] = audioread(v);
        x = mean(x, 2);
        if fsIn ~= fs, x = resample(x, fs, fsIn); end
        x = 0.9 * x / max(abs(x));
    end
    reprocess();
end

function browse()
    [f, p] = uigetfile({'*.wav;*.mp3;*.m4a;*.flac;*.ogg', 'Audio files'});
    if isequal(f, 0), return; end
    set(ddClip, 'Items', [ddClip.Items {f}], 'ItemsData', [ddClip.ItemsData {fullfile(p, f)}]);
    ddClip.Value = fullfile(p, f);
    loadClip();
end

function reprocess()
    sTrans.Value = round(sTrans.Value);
    P.retuneMs = sRetune.Value;
    P.smoothMs = sSmooth.Value;
    P.hyst = sHyst.Value;
    P.root = find(strcmp(ddKey.Items, ddKey.Value)) - 1;
    P.scale = ddScale.Value;
    P.transpose = sTrans.Value;
    P.octave = ddOctave.Value;

    lRetune.Text = sprintf('Retune time: %.0f ms', P.retuneMs);
    lSmooth.Text = sprintf('Detector smoothing: %.0f ms', P.smoothMs);
    lHyst.Text = sprintf('Hysteresis: %.2f semitones', P.hyst);
    lTrans.Text = sprintf('Transpose: %+d semitones', P.transpose);
    if sNoise.Value == 0
        lNoise.Text = 'Added noise: none';
    else
        lNoise.Text = sprintf('Added noise: %.2f (SNR %.0f dB)', sNoise.Value, -20*log10(sNoise.Value));
    end

    rng(0);   % same noise each time, so only the settings change the sound
    xn = x + sNoise.Value * sqrt(mean(x.^2)) * randn(size(x));

    fig.Pointer = 'watch'; drawnow;
    tic;
    [y, out] = autotune(xn, fs, P);
    elapsed = toc;
    fig.Pointer = 'arrow';

    plotPitch(ax, out);
    status.Text = sprintf('RMS error after correction: %.1f cents\nVoiced frames: %.0f%%\nProcessed in %.1f s', ...
        out.rmsCents, 100*mean(out.voiced), elapsed);
end

function playAudio(which)
    stopAudio();
    sig = y;
    if strcmp(which, 'original'), sig = xn; end
    player = audioplayer(sig / max(1, max(abs(sig))), fs);
    play(player);
end

function stopAudio()
    if ~isempty(player), stop(player); end
end

function saveAudio()
    [f, p] = uiputfile('*.wav', 'Save corrected audio', 'corrected.wav');
    if isequal(f, 0), return; end
    audiowrite(fullfile(p, f), y / max(1, max(abs(y))), fs);
    audiowrite(fullfile(p, ['original_' f]), xn / max(1, max(abs(xn))), fs);
end

function closeApp()
    stopAudio();
    delete(fig);
end
end
