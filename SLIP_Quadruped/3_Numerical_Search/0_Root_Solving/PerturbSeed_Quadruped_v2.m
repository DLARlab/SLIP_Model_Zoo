function out = PerturbSeed_Quadruped_v2(vector, level, mode)
%PERTURBSEED_QUADRUPED_V2 Add uniform random noise to a seed vector.
%   OUT = PerturbSeed_Quadruped_v2(VECTOR, LEVEL, MODE) returns VECTOR as a
%   column plus independent noise on every entry, uniform on (-1, 1) times
%       MODE 'Percent'   LEVEL/100 * max(|v|, 1)   (default; Noise mode "Percent")
%       otherwise        LEVEL                     (Noise mode "Absolute")
%   LEVEL = 0 or [] returns VECTOR unchanged and draws no random numbers.
%   The noise comes from rand, so rng fixes it. Nothing is wrapped or
%   bounded here: apply EventTimingRegulation to a perturbed X and
%   EnforcePositiveParameters_Quadruped_v2 to a perturbed Para, as the
%   GUI's Apply Noise button does.

    if nargin < 3 || isempty(mode)
        mode = 'Percent';
    end
    out = vector(:);
    if isempty(level) || level == 0
        return;
    end
    switch mode
        case 'Percent'
            scale = max(abs(out), 1);
            out = out + (level / 100) * scale .* (2 * rand(size(out)) - 1);
        otherwise
            out = out + level * (2 * rand(size(out)) - 1);
    end
end
