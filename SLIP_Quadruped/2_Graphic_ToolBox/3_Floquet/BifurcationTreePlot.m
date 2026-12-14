function fig = BifurcationTreePlot(folder, varargin)
%BIFURCATIONTREEPLOT The bifurcation tree of a data folder, in a window of its own.
%   BifurcationTreePlot(FOLDER) reads FOLDER/bifurcation_tree_edges.csv
%   (parent, daughter, status, rules_broken, ...) and draws two panels:
%     Tree      every branch named in an edge is a node, drawn left to
%               right from parent to daughter (rays of a _Rays folder are
%               named C<k>:<label>), coloured by its
%               continuum (C0, C1, C2, other); edges are solid when
%               certified, dashed when evident, dotted when candidate and
%               dash-dotted otherwise (hypothesis, same family). An edge
%               whose orbits break a contact rule, and a node most of whose
%               columns do, is grey.
%     Branches  every branch of FOLDER/C0, C1, C2 in mean speed vs energy
%               above the kinetic energy of the mean speed (E - v^2/2),
%               drawn solid in its gait colour (Gait_Identification).
%               Columns that break a contact rule (ContactAdmissibility,
%               physical settings: legs push, speed not negative, legs land
%               retracting) are grey.
%   Mean speed, energy and the verdict of each column are cached in
%   FOLDER/_Tree/branch_metrics.mat and recomputed for a changed file.
%   Names in the figure omit the parameter tokens and keep tags such as
%   _H and _dup3.
%   BifurcationTreePlot(FOLDER, 'Rays', 'hide') omits tree edges incident
%   to a file in a _Rays folder. The default 'show' includes these edges.
%   This option affects only the Tree panel.
%   FIG = BifurcationTreePlot(FOLDER, 'Visible', 'off') draws off screen.
%
%   Example:
%       BifurcationTreePlot('P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits');
%
%   See also ContactAdmissibility, FloquetPlot.

    visible = 'on';
    rays = 'show';
    for k = 1:2:numel(varargin)
        if strcmpi(varargin{k}, 'Visible')
            visible = varargin{k + 1};
        elseif strcmpi(varargin{k}, 'Rays')
            rays = varargin{k + 1};
        end
    end
    rays = validatestring(rays, {'show', 'hide'}, mfilename, 'Rays');
    fig = figure('Name', 'Bifurcation Tree', 'NumberTitle', 'off', 'Color', 'w', ...
        'Visible', visible, 'Position', [60 60 1900 860]);
    tl = tiledlayout(fig, 1, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
    metrics = BranchMetrics(folder);
    DrawTree(nexttile(tl, [1 2]), folder, metrics, strcmp(rays, 'show'));
    DrawBranches(nexttile(tl), metrics);
end

%% Tree graph
function DrawTree(ax, folder, metrics, showRays)
    file = fullfile(folder, 'bifurcation_tree_edges.csv');
    if ~isfile(file)
        text(ax, 0.5, 0.5, 'No bifurcation_tree_edges.csv', 'HorizontalAlignment', 'center');
        axis(ax, 'off');
        return;
    end
    E = readtable(file, 'Delimiter', ',', 'TextType', 'string');
    E = FillMissing(E);
    if ~showRays
        E = E(~(IsRay(E.parent) | IsRay(E.daughter)), :);
    end
    if isempty(E)
        title(ax, 'Tree');
        axis(ax, 'off');
        return;
    end
    names = unique([E.parent; E.daughter], 'stable');
    short = ShortName(names);
    G = digraph(ShortName(E.parent), ShortName(E.daughter), [], cellstr(short));
    h = plot(ax, G, 'Layout', 'layered', 'Direction', 'right', 'NodeLabel', cellstr(short), 'LineWidth', 1.5, ...
        'ArrowSize', 7, 'MarkerSize', 6, 'EdgeColor', [0.25 0.25 0.25], 'Interpreter', 'none', ...
        'NodeFontSize', 7);
    title(ax, 'Tree');
    axis(ax, 'off');
    % nodes: continuum colour, grey when most columns break a rule
    colours = containers.Map({'C0', 'C1', 'C2'}, {[0.49 0.18 0.56], [0 0.45 0.74], [0.85 0.33 0.10]});
    for i = 1:numel(names)
        c = [0.55 0.55 0.55];
        tok = regexp(char(names(i)), '^(C\d)/', 'tokens', 'once');
        if ~isempty(tok) && isKey(colours, tok{1}), c = colours(tok{1}); end
        m = metrics(strcmp({metrics.name}, char(names(i))));
        if ~isempty(m) && mean(~m.accepted) > 0.5, c = [0.7 0.7 0.7]; end
        highlight(h, char(short(i)), 'NodeColor', c);
    end
    % edges: line style by status, grey when the orbits break a rule
    for e = 1:height(E)
        s = lower(E.status(e));
        style = '-.';
        if startsWith(s, 'certified')
            style = '-';
        elseif startsWith(s, 'evident')
            style = '--';
        elseif startsWith(s, 'candidate')
            style = ':';
        end
        c = [0.25 0.25 0.25];
        if strlength(strtrim(E.rules_broken(e))) > 0, c = [0.7 0.7 0.7]; end
        highlight(h, char(ShortName(E.parent(e))), char(ShortName(E.daughter(e))), ...
            'LineStyle', style, 'EdgeColor', c);
    end
end

function E = FillMissing(E)
    for name = {'parent', 'daughter', 'status', 'rules_broken'}
        v = E.(name{1});
        if ~isstring(v), v = string(v); end
        v(ismissing(v)) = "";
        E.(name{1}) = v;
    end
end

function s = ShortName(names)
    % file name without folder, parameters and extension; rays (in a _Rays
    % folder) are prefixed with their continuum, e.g. C2:GN3_dup2
    names = string(names);
    s = regexprep(names, '^.*/', '');
    s = regexprep(s, '\.mat$', '');
    % BranchFileName puts the three base parameters before any named parameters.
    number = 'n?\d+(?:p\d+)?(?:en?\d+)?';
    parameterBlock = ['_' number '_' number '_' number ...
        '(?:_(?:ll|osa|lb|krl)' number ')*(?=_|$)'];
    s = regexprep(s, parameterBlock, '');
    ray = IsRay(names);
    s(ray) = regexprep(names(ray), '^(C\d)/.*$', '$1') + ":" + s(ray);
end

function tf = IsRay(names)
    tf = contains("/" + names, "/_Rays/");
end

%% Branches in mean speed vs energy
function DrawBranches(ax, metrics)
    hold(ax, 'on');
    grid(ax, 'on');
    for i = 1:numel(metrics)
        m = metrics(i);
        good = m.accepted;
        excess = m.energy - 0.5*m.meanSpeed.^2;      % energy above the kinetic energy of the mean speed
        xa = m.meanSpeed; ya = excess; xa(~good) = NaN;
        xb = m.meanSpeed; yb = excess; xb(good) = NaN;
        plot(ax, xb, yb, '-', 'Color', [0.72 0.72 0.72], 'LineWidth', 1.2, 'HandleVisibility', 'off');
        plot(ax, xa, ya, '-', 'Color', m.color, 'LineWidth', 1.6, ...
            'DisplayName', char(ShortName(m.name)));
    end
    xlabel(ax, 'mean speed');
    ylabel(ax, 'energy - (mean speed)^2/2');
    title(ax, 'Branches (grey: a contact rule broken)');
    legend(ax, 'Location', 'eastoutside', 'Interpreter', 'none');
end

%% Cached metrics of the branches of C0, C1, C2
function metrics = BranchMetrics(folder)
    cacheFolder = fullfile(folder, '_Tree');
    cacheFile = fullfile(cacheFolder, 'branch_metrics.mat');
    cache = struct('name', {}, 'datenum', {}, 'bytes', {}, 'meanSpeed', {}, 'energy', {}, ...
        'accepted', {}, 'color', {}, 'linetype', {});
    if isfile(cacheFile)
        C = load(cacheFile, 'cache');
        cache = C.cache;
    end
    files = struct('name', {}, 'folder', {}, 'datenum', {}, 'bytes', {}, 'rel', {});
    for c = {'C0', 'C1', 'C2'}
        d = dir(fullfile(folder, c{1}, '*.mat'));
        for k = 1:numel(d)
            files(end+1) = struct('name', d(k).name, 'folder', d(k).folder, ...
                'datenum', d(k).datenum, 'bytes', d(k).bytes, 'rel', [c{1} '/' d(k).name]); %#ok<AGROW>
        end
    end
    metrics = cache([]);
    changed = false;
    for k = 1:numel(files)
        j = find(strcmp({cache.name}, files(k).rel), 1);
        if ~isempty(j) && cache(j).datenum == files(k).datenum && cache(j).bytes == files(k).bytes
            metrics(end+1) = cache(j); %#ok<AGROW>
            continue;
        end
        S = load(fullfile(files(k).folder, files(k).name), 'results');
        adm = ContactAdmissibility(S.results);
        [~, ~, colour] = Gait_Identification(S.results);
        m = struct('name', files(k).rel, 'datenum', files(k).datenum, 'bytes', files(k).bytes, ...
            'meanSpeed', adm.meanSpeed, 'energy', adm.energy, 'accepted', adm.accepted, ...
            'color', colour, 'linetype', '-');
        metrics(end+1) = m; %#ok<AGROW>
        if isempty(j)
            cache(end+1) = m; %#ok<AGROW>
        else
            cache(j) = m;
        end
        changed = true;
    end
    if changed
        if ~isfolder(cacheFolder), mkdir(cacheFolder); end
        save(cacheFile, 'cache');
    end
end
