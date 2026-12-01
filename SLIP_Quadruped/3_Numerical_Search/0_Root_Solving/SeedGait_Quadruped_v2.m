function gait = SeedGait_Quadruped_v2(X)
%SEEDGAIT_QUADRUPED_V2 Gait of a seed, flagged when it is not identifiable.
%   GAIT = SeedGait_Quadruped_v2(X) classifies X (22x1, timings wrapped by
%   EventTimingRegulation first) with Gait_Identification. GAIT holds
%       valid   true when the gait name and abbreviation are both identified
%               (neither is '', 'unknown', 'n/a' or 'na', in any case)
%       type    gait name ('Unknown' if the classifier throws)
%       abbr    gait abbreviation
%       pattern, suspension, flights   parts of the abbreviation
%       key     what has to agree for two seeds to have the same gait:
%               footfall pattern + suspension letter of an asymmetrical
%               gait (FG1 and FG2 have key FG), the abbreviation of a
%               symmetrical one
%       reason  '' for a valid gait, else why it is not valid
%       text    'abbr (type)', as used in messages
%   See SeedGaitsMatch_Quadruped_v2 to compare two seeds.

    gait = struct('valid', false, 'type', 'Unknown', 'abbr', 'Unknown', ...
        'pattern', '', 'suspension', '', 'flights', NaN, 'key', 'Unknown', ...
        'reason', 'unknown gait');
    try
        regulatedX = EventTimingRegulation(X(:));
        [gaitType, gaitAbbr, ~, ~, info] = Gait_Identification(regulatedX);
        gait.type = strtrim(char(string(gaitType)));
        gait.abbr = strtrim(char(string(gaitAbbr)));
        gait.pattern = info.pattern;
        gait.suspension = info.suspension;
        gait.flights = info.flights;
        gait.key = info.key;
        invalidValues = {'', 'unknown', 'n/a', 'na'};
        gait.valid = ~any(strcmpi(gait.type, invalidValues)) && ...
            ~any(strcmpi(gait.abbr, invalidValues));
        if gait.valid
            gait.reason = '';
        else
            gait.reason = sprintf('classifier returned %s', GaitText(gait));
        end
    catch ME
        gait.reason = strrep(ME.message, sprintf('\n'), ' | ');
    end
    gait.text = GaitText(gait);
end

function text = GaitText(gait)
    text = sprintf('%s (%s)', gait.abbr, gait.type);
end
