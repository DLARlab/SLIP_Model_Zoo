function output = V3Path_v3(input)
%V3PATH_V3 Resolve recorded v3 locations without rewriting scientific records.
% Paths outside this checkout and unrecognized MATLAB path names are unchanged.
% The location map also routes new output at a historical location
% into its current directory. Numeric file/graphics handles pass through.
    output = input;
    if iscell(input)
        output = cellfun(@V3Path_v3, input, 'UniformOutput', false); return;
    end
    if isstring(input) && ~isscalar(input)
        output = arrayfun(@V3Path_v3, input); return;
    end
    if ~(ischar(input) || (isstring(input) && isscalar(input))) || isempty(input)
        return;
    end
    root = fileparts(mfilename('fullpath'));
    persistent storedRoot locations storedStamp
    mapFile = fullfile(root, 'Audits_v3', 'Folder_Organization', 'locations.json');
    info = dir(mapFile);
    if isempty(info) || info.isdir, return; end
    stamp = [info.datenum, info.bytes];
    if isempty(locations) || ~strcmp(storedRoot, root) || ~isequal(storedStamp, stamp)
        locations = jsondecode(fileread(mapFile)); storedRoot = root; storedStamp = stamp;
    end
    supplied = strrep(char(input), char(92), '/');
    prefix = [strrep(root, char(92), '/'), '/'];
    absolute = java.io.File(char(input)).isAbsolute();
    if absolute
        if ~startsWith(supplied, prefix), return; end
        relative = supplied(numel(prefix)+1:end);
    else
        relative = supplied;
    end
    target = relative;
    found = false;
    for k = 1:numel(locations.files)
        % jsondecode returns cells when JSON object fields differ in order
        % or optional fields. Neither changes the meaning of a path alias.
        if iscell(locations.files), record = locations.files{k};
        else, record = locations.files(k); end
        if strcmp(relative, record.old_path) || ...
                (isfield(record, 'aliases') && any(strcmp(relative, record.aliases)))
            literal = fullfile(root, record.old_path);
            if isfield(record, 'only_if_missing') && isequal(record.only_if_missing, true) && ...
                    (isfile(literal) || isfolder(literal))
                target = record.old_path;
            else
                target = record.new_path;
            end
            found = true; break;
        end
    end
    if ~found
        % Directory entries are ordered longest first; specific tasks win.
        for k = 1:numel(locations.directories)
            if iscell(locations.directories), record = locations.directories{k};
            else, record = locations.directories(k); end
            if strcmp(relative, record.old_path) || startsWith(relative, [record.old_path, '/'])
                target = [record.new_path, relative(numel(record.old_path)+1:end)];
                found = true; break;
            end
        end
    end
    if absolute || found, output = fullfile(root, target); end
    if isstring(input), output = string(output); end
end
