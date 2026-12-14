function parts = BranchNameParts(name)
%BRANCHNAMEPARTS Parts of a branch file name of the P2 naming convention.
%   PARTS = BranchNameParts(NAME) reads NAME (folder and extension
%   optional) as [C<k>_]<abbr>[_<tag>]_<kl>_<ks>_<J>[_...] and returns
%       valid       true when NAME follows the convention
%       continuum   'C1', 'C2', ... ('' without prefix)
%       prefix      'C1_', 'C2_', ... ('' without prefix)
%       abbr        gait abbreviation, e.g. 'HG2', 'PK1', 'PKIP1', 'TR-W',
%                   'PCIP', 'TRIP-W'
%       tag         'L', 'M', 'H' or one of them with a number ('' without)
%       family      abbr plus tag, e.g. 'HG2_H': with PREFIX, the name a
%                   2D scan or a parameter-varying run of this branch keeps
%       kl, ks, J   the parameters in the name (FileTokenValue: 2p5 -> 2.5)
%       rest        what follows J ('lb0p6', 'dup2', ...; '' if nothing)
%   Earlier names (BD1_10_20_2_BE, Ray1, scan_source, ...) are not valid.
%
%   See also BranchFileName.

    stem = char(string(name));
    slash = find(stem == '/' | stem == '\', 1, 'last');
    if ~isempty(slash)
        stem = stem(slash + 1:end);
    end
    stem = regexprep(stem, '\.mat$', '', 'ignorecase');   % no fileparts: a typed name may hold dots
    parts = struct('valid', false, 'continuum', '', 'prefix', '', 'abbr', '', 'tag', '', ...
        'family', '', 'kl', NaN, 'ks', NaN, 'J', NaN, 'rest', '');
    % Optional parts are matched one at a time: regexp leaves out the
    % tokens of groups that do not take part in a match.
    continuum = '';
    head = regexp(stem, '^(C\d+)_(.+)$', 'tokens', 'once');
    if ~isempty(head)
        continuum = head{1};
        stem = head{2};
    end
    number = '(n?\d+(?:p\d+)?(?:en?\d+)?)';             % FileValueToken
    gait = '((?:PK|APC|ATR|[BFHG])(?:IP)?[GEN]?\d|(?:PC|TR|TL)(?:IP)?(?:-[WA])?)';
    tail = ['_' number '_' number '_' number '((?:_.+)?)$'];
    tag = '';
    tokens = regexp(stem, ['^' gait '_([LMH]\d*)' tail], 'tokens', 'once');
    if isempty(tokens)
        tokens = regexp(stem, ['^' gait tail], 'tokens', 'once');
        if isempty(tokens)
            return;
        end
    else
        tag = tokens{2};
        tokens(2) = [];
    end
    parts.valid = true;
    parts.continuum = continuum;
    if ~isempty(continuum)
        parts.prefix = [continuum '_'];
    end
    parts.abbr = tokens{1};
    parts.tag = tag;
    parts.family = parts.abbr;
    if ~isempty(tag)
        parts.family = [parts.abbr '_' tag];
    end
    parts.kl = FileTokenValue(tokens{2});
    parts.ks = FileTokenValue(tokens{3});
    parts.J = FileTokenValue(tokens{4});
    if numel(tokens) >= 5
        parts.rest = regexprep(tokens{5}, '^_', '');
    end
end
