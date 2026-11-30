function Para = EnforcePositiveParameters_Quadruped_v2(Para)
%ENFORCEPOSITIVEPARAMETERS_QUADRUPED_V2 Keep the positive model parameters positive.
%   PARA = EnforcePositiveParameters_Quadruped_v2(PARA) returns PARA (7x1:
%   k_leg, k_swing, J_pitch, l_leg, phi_neutral, l_b, k_r_leg) as a column
%   with every entry except phi_neutral (entry 5) bounded below by 1e-6.

    Para = Para(:);
    positiveIdx = [1, 2, 3, 4, 6, 7];
    Para(positiveIdx) = max(Para(positiveIdx), 1e-6);
end
