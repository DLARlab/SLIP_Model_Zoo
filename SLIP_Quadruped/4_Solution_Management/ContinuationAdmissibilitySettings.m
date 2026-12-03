function s = ContinuationAdmissibilitySettings(opts)
%CONTINUATIONADMISSIBILITYSETTINGS Contact-rule settings of a continuation.
%   S = ContinuationAdmissibilitySettings() returns the defaults:
%       AllowTension        false   a stance leg may not pull on the ground
%       AllowNegativeSpeed  false   the mean speed may not turn negative
%       RequireRetraction   true    every leg must land retracting
%       PushTolerance       1e-6    leg force counted as pulling below -tol
%       SpeedTolerance      1e-6    |mean speed| counted as in place
%       RetractionMinSpeed  0.05    retraction not tested below this speed
%   S = ContinuationAdmissibilitySettings(OPTS) overrides fields of OPTS
%   (other fields of OPTS are ignored); OPTS.Preset = 'search' starts from
%   the bifurcation-search preset (AllowTension and AllowNegativeSpeed on,
%   RequireRetraction on), 'physical' from the defaults.
%
%   A rule the settings forbid stops a continuation at the first column
%   that breaks it (the column is kept and flagged); a rule they allow only
%   flags the columns (ContactAdmissibility).

    s = struct('AllowTension', false, 'AllowNegativeSpeed', false, 'RequireRetraction', true, ...
        'PushTolerance', 1e-6, 'SpeedTolerance', 1e-6, 'RetractionMinSpeed', 0.05);
    if nargin < 1 || isempty(opts), return; end
    if isfield(opts, 'Preset') && ~isempty(opts.Preset)
        switch lower(char(opts.Preset))
            case 'search'
                s.AllowTension = true; s.AllowNegativeSpeed = true; s.RequireRetraction = true;
            case 'physical'
            otherwise
                error('ContinuationAdmissibilitySettings:UnknownPreset', ...
                    'Preset must be ''physical'' or ''search''.');
        end
    end
    names = fieldnames(s);
    for i = 1:numel(names)
        if isfield(opts, names{i}) && ~isempty(opts.(names{i}))
            s.(names{i}) = opts.(names{i});
        end
    end
    s.AllowTension = logical(s.AllowTension);
    s.AllowNegativeSpeed = logical(s.AllowNegativeSpeed);
    s.RequireRetraction = logical(s.RequireRetraction);
end
