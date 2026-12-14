function groups = CoupletRays(setName)
%COUPLETRAYS Inventory the asymmetrical couplet rays by parent crossing.
%   GROUPS = CoupletRays(SETNAME) reads the C0 and C1 ray files and edge
%   table for one SymSets parameter set. GROUPS is in S0/S1, parent, and
%   parent column order. The default ray is first in each group's members.
%   BuildCouplet(SETNAME, K) uses that ray. BuildCouplet(SETNAME, K, NAME)
%   accepts any GROUPS(K).members entry by its name.

    sets = SymSets();
    set = sets(strcmp({sets.name}, setName));
    assert(isscalar(set), 'CoupletRays:UnknownSet', 'Unknown set %s.', char(setName));
    p2Folder = fileparts(fileparts(set.folder));
    asymFolder = fullfile(p2Folder, '2_Asymmetrical_Gaits', set.name);
    edges = readtable(fullfile(asymFolder, 'bifurcation_tree_edges.csv'), 'TextType', 'string');
    daughters = replace(edges.daughter, '\', '/');

    groups = struct('set', {}, 'continuum', {}, 'parent', {}, 'columns', {}, ...
        'crossingEnergy', {}, 'crossingSpeed', {}, 'computedFile', {}, ...
        'computedName', {}, 'computedClass', {}, 'imageClass', {}, ...
        'members', {}, 'edgeReferenced', {});
    rays = struct('member', {}, 'continuum', {}, 'parent', {}, 'columns', {}, ...
        'firstColumn', {}, 'edgeReferenced', {});
    for k = 0:1
        sourceContinuum = sprintf('C%d', k);
        continuum = sprintf('S%d', k);
        folder = fullfile(asymFolder, sourceContinuum, '_Rays');
        files = [dir(fullfile(folder, 'APC*.mat')); dir(fullfile(folder, 'ATR*.mat'))];
        for f = 1:numel(files)
            name = files(f).name;
            file = fullfile(folder, name);
            data = load(file, 'ray', 'results');
            assert(size(data.results, 1) == 29 && ~isempty(data.results) && ...
                numel(data.ray.columns) == 2 && isscalar(data.ray.number), ...
                'CoupletRays:InvalidRay', 'Invalid couplet ray metadata or results in %s.', file);
            member = struct('name', name, 'class', name(1:3), ...
                'number', double(data.ray.number), 'file', file);
            relativeFile = [sourceContinuum '/_Rays/' name];
            rays(end+1) = struct('member', member, 'continuum', continuum, ...
                'parent', char(data.ray.parent), 'columns', double(data.ray.columns(:).'), ...
                'firstColumn', data.results(:, 1), ...
                'edgeReferenced', any(strcmp(daughters, relativeFile))); %#ok<AGROW>
        end
    end
    if isempty(rays), return; end

    % The first ray of each sorted crossing is the default build. Use the
    % name to break ray.number ties, independent of directory order.
    members = [rays.member];
    columns = vertcat(rays.columns);
    keys = table(string({rays.continuum}).', string({rays.parent}).', ...
        columns(:, 1), columns(:, 2), strcmp({members.class}, 'ATR').', ...
        ~[rays.edgeReferenced].', [members.number].', string({members.name}).');
    [~, order] = sortrows(keys);
    rays = rays(order);

    first = 1;
    while first <= numel(rays)
        computed = rays(first);
        last = first;
        while last < numel(rays) && strcmp(computed.parent, rays(last+1).parent) && ...
                isequal(computed.columns, rays(last+1).columns)
            last = last + 1;
        end
        adm = ContactAdmissibility(computed.firstColumn);
        member = computed.member;
        imageClass = 'ATR';
        if strcmp(member.class, 'ATR'), imageClass = 'APC'; end
        groups(end+1) = struct('set', set.name, 'continuum', computed.continuum, ...
            'parent', computed.parent, 'columns', computed.columns, ...
            'crossingEnergy', adm.energy, 'crossingSpeed', adm.meanSpeed, ...
            'computedFile', member.file, 'computedName', member.name, ...
            'computedClass', member.class, 'imageClass', imageClass, ...
            'members', [rays(first:last).member], ...
            'edgeReferenced', computed.edgeReferenced); %#ok<AGROW>
        first = last + 1;
    end
end
