function plotPitch(ax, out)
% Plot the measured, smoothed, target and corrected pitch over time,
% with a line for each note in the key.

cla(ax);
hold(ax, 'on');

v = [out.d; out.outNote];
v = v(isfinite(v));
if isempty(v), v = 60; end
lo = floor(min(v)) - 1;
hi = ceil(max(v)) + 1;

names = {'C','C#','D','D#','E','F','F#','G','G#','A','A#','B'};
for n = out.allowed(out.allowed >= lo & out.allowed <= hi)
    yline(ax, n, ':', sprintf('%s%d', names{mod(n,12)+1}, floor(n/12)-1), ...
        'Color', [0.6 0.6 0.6], 'LabelHorizontalAlignment', 'left');
end

h1 = plot(ax, out.t, out.d, 'Color', [0.75 0.75 0.75]);
h2 = plot(ax, out.t, out.dS, 'b', 'LineWidth', 1.5);
h3 = plot(ax, out.t, out.target, 'k--', 'LineWidth', 1.5);
h4 = plot(ax, out.t, out.outNote, 'r', 'LineWidth', 1.5);
hold(ax, 'off');

ylim(ax, [lo hi]);
xlim(ax, [0 max(out.t)]);
xlabel(ax, 'Time (s)');
ylabel(ax, 'Note number (60 = middle C)');
legend(ax, [h1 h2 h3 h4], {'Detected (raw)', 'Detected (smoothed)', 'Target', ...
    'Corrected (re-measured)'}, 'Location', 'northeastoutside');
end
