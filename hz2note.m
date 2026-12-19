function n = hz2note(f)
% Convert Hz to a note number. 69 is A4 (440 Hz) and 60 is middle C.
n = 69 + 12 * log2(f / 440);
end
