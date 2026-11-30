function seed = ApplySeedEdits_Quadruped_v2(seed, stateValues, timingValues, parameterValues)
%APPLYSEEDEDITS_QUADRUPED_V2 Apply entry-by-entry edits to a seed.
%   SEED = ApplySeedEdits_Quadruped_v2(SEED, STATEVALUES, TIMINGVALUES, PARAMETERVALUES)
%   replaces single entries of SEED.X (22x1) and SEED.Para (7x1), as the
%   Tune column of the GUI's seed tables does:
%       STATEVALUES      X(1:13)   dx, y, dy, phi, dphi, alphaBL, dalphaBL,
%                                  alphaFL, dalphaFL, alphaBR, dalphaBR,
%                                  alphaFR, dalphaFR
%       TIMINGVALUES     X(14:22)  tBL_TD, tBL_LO, tFL_TD, tFL_LO, tBR_TD,
%                                  tBR_LO, tFR_TD, tFR_LO, tAPEX
%       PARAMETERVALUES  Para      k_leg, k_swing, J_pitch, l_leg,
%                                  phi_neutral, l_b, k_r_leg
%   An entry that is NaN or Inf, or beyond the end of a shorter (or empty)
%   vector, keeps the seed value. The timings are then wrapped by
%   EventTimingRegulation and the parameters bounded by
%   EnforcePositiveParameters_Quadruped_v2. Other fields of SEED are kept.
%
%   Example (raise the forward speed and the leg stiffness of a seed):
%       seed = ApplySeedEdits_Quadruped_v2(seed, [seed.X(1) + 0.1; NaN(12, 1)], [], [21; NaN(6, 1)]);

    if nargin < 2, stateValues = []; end
    if nargin < 3, timingValues = []; end
    if nargin < 4, parameterValues = []; end

    X = seed.X(:);
    state = MergeEdits(X(1:13), stateValues);
    timing = MergeEdits(X(14:22), timingValues);
    seed.X = EventTimingRegulation([state; timing]);
    seed.Para = EnforcePositiveParameters_Quadruped_v2(MergeEdits(seed.Para(:), parameterValues));
end

function values = MergeEdits(values, edits)
    edits = edits(:);
    for i = 1:min(numel(values), numel(edits))
        if isfinite(edits(i))
            values(i) = edits(i);
        end
    end
end
