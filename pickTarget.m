function target = pickTarget(note, voiced, allowed, hyst)
%{ 
Choose the nearest note in the key. To stop it flickering between two
notes, only switch once the pitch is more than hyst semitones past the
halfway point.
%}

target = nan(size(note));
current = NaN;

for k = 1:numel(note)
    if ~voiced(k)
        current = NaN;
        continue
    end
    [~, i] = min(abs(allowed - note(k)));
    nearest = allowed(i);
    distToCurrent = abs(note(k) - current);
    distToNearest = abs(note(k) - nearest);
    if isnan(current) || distToCurrent - distToNearest > 2*hyst   % closer to the new note
        current = nearest;
    end
    target(k) = current;
end
end
