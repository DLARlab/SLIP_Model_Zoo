function [file, layout] = ArtifactOutputPath_v3(kind, id, role, extension)
%ARTIFACTOUTPUTPATH_V3 Allocate a short, portable audit or report output name.
% Full task names, owner IDs and timestamps belong in the artifact metadata.
% This creates the parent directory and refuses an existing output file.
% It does not redirect historical inputs or change their recorded identities.
    kinds = {'audits', 'spectra', 'logs', 'reports'};
    folders = {'Audits', 'Spectra', 'Logs', 'Reports'};
    kind = scalarText(kind); id = scalarText(id);
    role = scalarText(role); extension = scalarText(extension);
    at = find(strcmp(kind, kinds));
    assert(isscalar(at), 'ArtifactPath:Kind', ...
        'Use audits, spectra, logs or reports.');
    slug(id, 24); slug(role, 48);
    formats = {'mat','json','md','txt','log','pdf','png','svg','eps','fig', ...
        'csv','zip','html','tex'};
    assert(ismember(extension, formats), 'ArtifactPath:Extension', ...
        'Use a registered lowercase extension without a leading dot.');

    relative = ['Audits_v3/' folders{at} '/' id '/' role '.' extension];
    reference = ['D:\SLIP_Model_Zoo\SLIP_Quadruped_v3\' ...
        strrep(relative, '/', '\')];
    components = strsplit(relative, '/');
    assert(numel(reference) <= 220 && all(cellfun(@numel, components) <= 100), ...
        'ArtifactPath:Length', 'The Windows reference path exceeds the portable layout.');
    root = char(java.io.File(V3Root_v3()).getCanonicalPath());
    file = fullfile(root, strrep(relative, '/', filesep));
    parent = fileparts(file); cursor = parent;
    while ~strcmp(cursor, root)
        assert(startsWith(cursor, [root filesep]) && ...
            ~java.nio.file.Files.isSymbolicLink(java.io.File(cursor).toPath()), ...
            'ArtifactPath:Symlink', 'Output ancestors must stay inside the real v3 tree.');
        assert(~isfile(cursor), 'ArtifactPath:Parent', ...
            'An output parent is an existing file.');
        sameCase(cursor);
        cursor = fileparts(cursor);
    end
    assert(~isfile(file) && ~isfolder(file) && ...
        ~java.nio.file.Files.isSymbolicLink(java.io.File(file).toPath()), ...
        'ArtifactPath:Exists', 'Refuse an existing output rather than overwrite it.');
    sameCase(file);
    if ~isfolder(parent)
        [created, message] = mkdir(parent);
        assert(created, 'ArtifactPath:Create', '%s', message);
    end
    layout = struct('schema', 'portable-artifact-output-layout-v1', ...
        'v3_relative_path', relative, 'kind', kind, 'id', id, 'role', role, ...
        'extension', extension, 'windows_reference_path', reference, ...
        'windows_reference_UTF16_units', numel(reference), ...
        'maximum_windows_reference_UTF16_units', 220, ...
        'maximum_component_UTF16_units', 100, ...
        'historical_input_resolution_or_overwrite_performed', false);
end

function sameCase(path)
    parent = fileparts(path);
    if ~isfolder(parent), return; end
    [~, name, extension] = fileparts(path); name = [name extension];
    siblings = dir(parent); matches = strcmpi({siblings.name}, name);
    assert(~any(matches & ~strcmp({siblings.name}, name)), ...
        'ArtifactPath:CaseCollision', 'An existing name collides on Windows.');
end

function value = scalarText(value)
    assert((ischar(value) && isrow(value)) || ...
        (isstring(value) && isscalar(value) && ~ismissing(value)), ...
        'ArtifactPath:Text', 'Names must be scalar text.');
    value = char(value);
end

function slug(value, maximum)
    assert(~isempty(regexp(value, '^[a-z0-9][a-z0-9_-]*$', 'once')) && ...
        numel(value) <= maximum, 'ArtifactPath:Name', ...
        'Use a short lowercase ASCII name with digits, hyphens or underscores.');
    assert(isempty(regexp(value, '^(con|prn|aux|nul|com[1-9]|lpt[1-9])$', 'once')), ...
        'ArtifactPath:Reserved', 'Windows device names cannot identify an artifact.');
end
