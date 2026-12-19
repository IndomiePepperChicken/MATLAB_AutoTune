function notes = allowedNotes(root, scale)
% Every note number (0-127) in the chosen key and scale. root: 0 = C, 1 = C# etc.

switch scale
    case 'Major',      pattern = [0 2 4 5 7 9 11];
    case 'Minor',      pattern = [0 2 3 5 7 8 10];
    case 'Pentatonic', pattern = [0 2 4 7 9];
    otherwise,         pattern = 0:11;   % Chromatic: all 12 notes
end

notes = [];
for n = 0:127
    if any(mod(n - root, 12) == pattern)    % check is this note in the scale?
        notes(end+1) = n;
    end
end
end
