function sec = PoincareSection(spec, varargin)
%POINCARESECTION Build or validate a quadruped Poincare section definition.
%   SEC = PoincareSection(SPEC) accepts a case-insensitive section label:
%       'apex' or 'apex/option2' (default), 'apex/highest', 'apex/target'
%       'touchdown/BL', 'liftoff/BL' and the same labels for FL, BR and FR.
%   A previously built section struct is validated and returned as supplied.
%
%   SEC = PoincareSection(LABEL, Name, Value, ...) overrides:
%       TransversalityTol   1e-2  (minimum absolute crossing rate)
%       EventGapTol          1e-4  (minimum event separation, fraction of T)
%       TieTolerance         1e-8  (event tie separation, fraction of T)
%       TargetPhaseBL        []    (scalar or vector, required by apex/target)
%
%   LegIndex uses BL FL BR FR order. EventIndex is zero at an apex and
%   otherwise indexes E(1:8). EliminatedState indexes the section-normal
%   state (dy or the section leg's angle). Event sections store the left
%   limit of the state, before the resets at time zero.
%
%   See also SectionCrossings, PoincareSectionResidual, PoincareSectionShift.

    if nargin < 1, spec = 'apex'; end
    opts = struct('TransversalityTol', 1e-2, 'EventGapTol', 1e-4, ...
        'TieTolerance', 1e-8, 'TargetPhaseBL', []);
    names = fieldnames(opts);
    if isstruct(spec)
        if ~isempty(varargin)
            error('PoincareSection:InvalidOptions', ...
                'Name-value options require a section label.');
        end
        sec = ValidateSection(spec, opts, names);
        return;
    end

    if mod(numel(varargin), 2) ~= 0
        error('PoincareSection:InvalidOptions', 'Options must be name-value pairs.');
    end
    for k = 1:2:numel(varargin)
        name = varargin{k};
        if ~IsText(name)
            error('PoincareSection:UnknownOption', 'Option names must be text.');
        end
        idx = find(strcmpi(name, names), 1);
        if isempty(idx)
            error('PoincareSection:UnknownOption', 'Unknown option ''%s''.', char(name));
        end
        opts.(names{idx}) = varargin{k+1};
    end
    sec = BuildSection(spec, opts);
end

function sec = BuildSection(spec, opts)
    if ~IsText(spec)
        error('PoincareSection:UnknownLabel', 'The section label must be text.');
    end
    label = lower(strtrim(char(spec)));
    type = 'apex'; leg = ''; rule = ''; legIndex = 0; eventIndex = 0;
    eliminated = 3;
    stored = 'State at the downward zero crossing of dy.';
    switch label
        case {'apex', 'apex/option2'}
            label = 'apex/option2'; rule = 'option2';
        case 'apex/highest'
            rule = 'highest';
        case 'apex/target'
            rule = 'target';
        otherwise
            tokens = regexp(label, '^(touchdown|liftoff)/(bl|fl|br|fr)$', 'tokens', 'once');
            if isempty(tokens)
                error('PoincareSection:UnknownLabel', 'Unknown section label ''%s''.', label);
            end
            type = tokens{1}; leg = upper(tokens{2});
            legIndex = find(strcmp(leg, {'BL','FL','BR','FR'}));
            eventIndex = 2*legIndex - strcmp(type, 'touchdown');
            eliminated = 4 + 2*legIndex;
            label = [type '/' leg];
            stored = 'Left limit before every reset at time zero.';
    end

    ValidateTolerance(opts.TransversalityTol, 'TransversalityTol');
    ValidateTolerance(opts.EventGapTol, 'EventGapTol');
    ValidateTolerance(opts.TieTolerance, 'TieTolerance');
    target = opts.TargetPhaseBL;
    if ~(isnumeric(target) && isreal(target) && (isempty(target) || isvector(target)) ...
            && all(isfinite(target(:))))
        error('PoincareSection:InvalidTarget', 'TargetPhaseBL must be a finite numeric scalar or vector.');
    end
    if strcmp(rule, 'target') && isempty(target)
        error('PoincareSection:MissingTarget', 'Section ''apex/target'' needs TargetPhaseBL.');
    end

    sec = struct('Type', type, 'Leg', leg, 'LegIndex', legIndex, ...
        'EventIndex', eventIndex, 'Rule', rule, 'TargetPhaseBL', target, ...
        'Label', label, 'EliminatedState', eliminated, ...
        'TransversalityTol', opts.TransversalityTol, 'EventGapTol', opts.EventGapTol, ...
        'TieTolerance', opts.TieTolerance, 'StoredState', stored, 'Version', 1);
end

function sec = ValidateSection(sec, opts, names)
    if ~isscalar(sec) || ~all(isfield(sec, [{'Label'}; names]))
        error('PoincareSection:InvalidSection', 'Expected a scalar section definition with all required fields.');
    end
    for k = 1:numel(names)
        opts.(names{k}) = sec.(names{k});
    end
    expected = BuildSection(sec.Label, opts);
    fields = fieldnames(expected);
    if ~all(isfield(sec, fields))
        error('PoincareSection:InvalidSection', 'The section definition is missing required fields.');
    end
    fields(strcmp(fields, 'StoredState')) = [];
    for k = 1:numel(fields)
        name = fields{k};
        if ~isequal(sec.(name), expected.(name))
            error('PoincareSection:InvalidSection', ...
                'Field ''%s'' is inconsistent with section ''%s''.', name, expected.Label);
        end
    end
    if ~IsText(sec.StoredState) || isempty(strtrim(char(sec.StoredState)))
        error('PoincareSection:InvalidSection', 'StoredState must describe the stored state convention.');
    end
end

function ValidateTolerance(value, name)
    if ~(isnumeric(value) && isreal(value) && isscalar(value) && isfinite(value) && value >= 0)
        error('PoincareSection:InvalidTolerance', '%s must be a finite nonnegative scalar.', name);
    end
end

function tf = IsText(value)
    tf = (ischar(value) && isrow(value)) || (isstring(value) && isscalar(value) && ~ismissing(value));
end
