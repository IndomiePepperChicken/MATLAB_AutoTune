function y = lowpass1(x, alpha, voiced, resetValue)
%{
Simple smoothing filter: each output moves a fraction alpha of the way 
toward the input. Only runs on voiced frames, and starts over at
resetValue at the beginning of each voiced stretch.
%}

y = nan(size(x));
state = 0;
wasVoiced = false;

for k = 1:numel(x)
    if ~voiced(k)
        wasVoiced = false;
        continue
    end
    if ~wasVoiced
        state = resetValue;
        if isnan(resetValue)
            state = x(k); 
        end
    end
    state = state + alpha * (x(k) - state);
    y(k) = state;
    wasVoiced = true;
end
end
