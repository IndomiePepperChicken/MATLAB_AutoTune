function y = psolaShift(x, f0, shiftFrames, fs, N, hop)

%{
Shift pitch with TD-PSOLA: cut the voice into short pieces (two pitch
periods long), then place them closer together to raise the pitch or
further apart to lower it. Each piece keeps its shape, so the voice
keeps its natural character.

 Method: E. Moulines and F. Charpentier, "Pitch-synchronous waveform
   processing techniques for text-to-speech synthesis using diphones,"
   Speech Communication, vol. 9, no. 5-6, pp. 453-467, 1990.
   doi:10.1016/0167-6393(90)90021-z
 Implementation: simplified version written with AI assistance (Claude).
   Pieces are spaced one measured period apart instead of being lined up
   with each pulse of the voice as in the full method.
%}

x = x(:);
L = numel(x);
K = numel(f0);

% Look up the pitch and shift for every sample
k = round(((1:L)' - 1 - N/2) / hop) + 1;   
k(k < 1) = 1;                             
k(k > K) = K;
period = fs ./ f0(k);
unvoiced = isnan(period);
period(unvoiced) = round(0.01*fs);                         
centers = (0:K-1)' * hop + N/2 + 1;
ratio = 2.^(interp1(centers, shiftFrames, (1:L)', 'linear', 0) / 12);
ratio(unvoiced) = 1;

% Mark the input once per pitch period
ta = 1;
while ta(end) + period(round(ta(end))) <= L
    ta(end+1) = ta(end) + period(round(ta(end))); 
end

% Build the output: place a copy of the nearest piece every period/ratio samples
y = zeros(L, 1);
wsum = zeros(L, 1);
ts = 1;
while ts <= L
    [~, i] = min(abs(ta - ts));
    c = min(round(ta(i)), L);
    half = round(period(c));
    for j = -half:half
        from = c + j;
        to = round(ts) + j;
        if from >= 1 && from <= L && to >= 1 && to <= L
            w = 0.5 + 0.5*cos(pi*j/(half + 1));    
            y(to) = y(to) + w * x(from);
            wsum(to) = wsum(to) + w;
        end
    end
    ts = ts + period(round(ts)) / ratio(round(ts));
end

y = y ./ max(wsum, 1);    
end
