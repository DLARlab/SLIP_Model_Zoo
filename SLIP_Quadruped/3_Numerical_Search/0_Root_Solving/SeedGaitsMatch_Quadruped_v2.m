function [matches, gait1, gait2] = SeedGaitsMatch_Quadruped_v2(seed1, seed2)
%SEEDGAITSMATCH_QUADRUPED_V2 Whether two seeds have the same identifiable gait.
%   [MATCHES, GAIT1, GAIT2] = SeedGaitsMatch_Quadruped_v2(SEED1, SEED2) takes
%   two solutions (22x1) or two gait structs from SeedGait_Quadruped_v2.
%   MATCHES is true when both gaits are valid and their names and
%   abbreviations agree (case-insensitive). A continuation seed pair must
%   match.

    gait1 = AsGait(seed1);
    gait2 = AsGait(seed2);
    matches = gait1.valid && gait2.valid && ...
        strcmpi(gait1.type, gait2.type) && strcmpi(gait1.abbr, gait2.abbr);
end

function gait = AsGait(seed)
    if isstruct(seed)
        gait = seed;
    else
        gait = SeedGait_Quadruped_v2(seed);
    end
end
