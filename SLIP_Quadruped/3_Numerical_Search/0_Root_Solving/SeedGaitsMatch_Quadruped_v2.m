function [matches, gait1, gait2] = SeedGaitsMatch_Quadruped_v2(seed1, seed2)
%SEEDGAITSMATCH_QUADRUPED_V2 Whether two seeds have the same identifiable gait.
%   [MATCHES, GAIT1, GAIT2] = SeedGaitsMatch_Quadruped_v2(SEED1, SEED2) takes
%   two solutions (22x1) or two gait structs from SeedGait_Quadruped_v2.
%   MATCHES is true when both gaits are valid and their keys agree
%   (case-insensitive): footfall pattern and suspension letter of an
%   asymmetrical gait (the flight count may differ, FG1 matches FG2), the
%   abbreviation of a symmetrical gait. A continuation seed pair must match.

    gait1 = AsGait(seed1);
    gait2 = AsGait(seed2);
    matches = gait1.valid && gait2.valid && strcmpi(GaitKey(gait1), GaitKey(gait2));
end

function key = GaitKey(gait)
    % Gait structs saved before the key existed: the abbreviation without
    % its flight count (FG1 -> FG).
    if isfield(gait, 'key') && ~isempty(gait.key)
        key = gait.key;
    else
        key = regexprep(strtrim(char(string(gait.abbr))), '\d+$', '');
    end
end

function gait = AsGait(seed)
    if isstruct(seed)
        gait = seed;
    else
        gait = SeedGait_Quadruped_v2(seed);
    end
end
