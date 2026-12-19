function y = shiftAudio(x, shiftFrames, N, hop)
%{
Shift pitch by shiftFrames in MATLAB
The audio is shifted in overlapping blocks that are faded together.
%}

H = 2048;      % a new block every ~ 46 ms
F = 1024;      % fade between blocks (~ 23 ms)
B = H + F;
pad = 4096;    % extra audio on each side so shiftPitch can settle

win = sqrt(hann(1024, 'periodic'));

x = x(:);
L = numel(x);
xz = [zeros(B,1); x; zeros(2*B,1)];
yz = zeros(size(xz));

r = 0.5 - 0.5*cos(pi*((0:F-1)' + 0.5)/F);
w = [r; ones(B - 2*F, 1); flipud(r)];        % fades add up to 1, so the volume stays even

centers = (0:numel(shiftFrames)-1)' * hop + N/2 + B;

for b = 1:H:numel(xz)-B+1
    s = interp1(centers, shiftFrames, b + B/2, 'linear', 0);
    idx = (b:b+B-1)';
    if s == 0
        seg = xz(idx);
    else
        i0 = max(1, b - pad);
        i1 = min(numel(xz), b + B - 1 + pad);
        chunk = xz(i0:i1);
        while abs(s) > 24                            % shiftPitch can't do huge shifts at once, so split them
            chunk = shiftPitch(chunk, 24*sign(s), 'LockPhase', true, ...
                'PreserveFormants', true, 'Window', win, 'OverlapLength', 896);
            s = s - 24*sign(s);
        end
        chunk = shiftPitch(chunk, s, 'LockPhase', true, ...
            'PreserveFormants', true, 'Window', win, 'OverlapLength', 896);
        seg = chunk(idx - i0 + 1);
    end
    yz(idx) = yz(idx) + w .* seg;
end

y = yz(B+1 : B+L);
end
