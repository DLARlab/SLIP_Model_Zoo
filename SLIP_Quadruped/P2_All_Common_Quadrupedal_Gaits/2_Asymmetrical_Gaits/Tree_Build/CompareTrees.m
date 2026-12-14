function CompareTrees()
%COMPARETREES Compare junctions and branches across four tree sets.
%   Run after building the edge tables for the four tree sets, with the
%   quadruped folders on the MATLAB path. Writes tree_links.csv and
%   tree_branches.png in Tree_Build/Comparison, replacing existing outputs.
%   The figure shows both continua, a close-up of second-continuum junctions
%   and a low-speed view that includes the separate half-bounds. Both close-ups
%   show the difference from BG2. E and v are dimensionless energy and speed.
%   Marks 10 and 11 are measured at the end of the daughter branch.
%
%   See also BuildC2, BuildTree, TreeParameterSet.

    buildFolder = fileparts(mfilename('fullpath'));
    sets = ComparisonSets();
    edgeTables = cell(size(sets));
    for k = 1:numel(sets)
        edgeTables{k} = ReadEdgeTable(sets(k).folder, 'CompareTrees', sets(k).missingAdvice);
    end

    links = ComparisonLinks();
    junctions = struct('marks', links.mark, 'continuum', links.continuum, ...
        'speeds', NaN(height(links), numel(sets)), ...
        'energies', NaN(height(links), numel(sets)));
    linkTable = links(:, {'mark', 'link'});
    for k = 1:numel(sets)
        setInfo = sets(k);
        sets(k).branches = TreeFiles(setInfo.folder);
        sets(k).bgBranch = BranchPath(setInfo.params, setInfo.bgId);
        sets(k).bg2Branch = BranchPath(setInfo.params, setInfo.bg2Id);
        [speeds, energies, statuses] = MeasureLinks(edgeTables{k}, links, setInfo);
        junctions.speeds(:, k) = speeds;
        junctions.energies(:, k) = energies;
        present = statuses ~= "";
        linkTable.(setInfo.csvPrefix + "_mean_speed") = FormatValues(speeds, present);
        linkTable.(setInfo.csvPrefix + "_energy") = FormatValues(energies, present);
        linkTable.(setInfo.csvPrefix + "_status") = statuses;
    end

    outputFolder = fullfile(buildFolder, 'Comparison');
    EnsureFolder(outputFolder);
    csvTemporary = [tempname(outputFolder) '.csv'];
    pngTemporary = [tempname(outputFolder) '.png'];
    csvCleanup = onCleanup(@() DeleteTemporaryFile(csvTemporary));
    pngCleanup = onCleanup(@() DeleteTemporaryFile(pngTemporary));
    fig = figure('Name', 'Tree Branch Comparison', 'NumberTitle', 'off', ...
        'Color', 'w', 'Visible', 'off');
    figureCleanup = onCleanup(@() close(fig));
    PlotTreeComparison(fig, sets, junctions);
    writetable(linkTable, csvTemporary);
    exportgraphics(fig, pngTemporary, 'Resolution', 150);
    PublishFile(csvTemporary, fullfile(outputFolder, 'tree_links.csv'), true);
    PublishFile(pngTemporary, fullfile(outputFolder, 'tree_branches.png'), true);
end

function sets = ComparisonSets()
    names = ["10_20_2", "10_20_0p85_ll0p65", "10_20_0p85_ll0p7", "10_20_1_ll0p8"];
    csvPrefixes = ["s10_20_2", "s0p85_ll0p65", "s0p85_ll0p7", "s1_ll0p8"];
    sets = repmat(struct('bgId', "C1_BG", 'bg2Id', "C2_BG"), size(names));
    for k = 1:numel(names)
        name = names(k);
        params = TreeParameterSet(name);
        sets(k).folder = params.folder;
        sets(k).name = name;
        sets(k).csvPrefix = csvPrefixes(k);
        sets(k).title = sprintf('J %.2g, leg length %.2f', params.P(3), params.P(4));
        sets(k).legLength = params.P(4);
        sets(k).params = params;
        sets(k).missingAdvice = sprintf(['Run BuildC0C1(''%s'') and BuildC2(''%s''). ' ...
            'If the branches and rays already exist, run BuildC2(''%s'', ''edges'').'], ...
            name, name, name);
    end
end

function links = ComparisonLinks()
    % Continuum follows the branches drawn at each junction.
    rows = [
        "0", "PIP to PK", "C0_PKIP", "C1_PK", "pipHeight";
        "A", "PK to the six bounds and half-bounds", "C1_PK", "C1_BG", "A";
        "B", "BG to HG", "C1_BG", "C1_HG", "B";
        "C", "BE to HE", "C1_BE", "C1_HE", "C";
        "D", "BG to FG", "C1_BG", "C1_FG", "D";
        "E", "BE to FE", "C1_BE", "C1_FE", "E";
        "F", "FG to GG", "C1_FG", "C1_GG", "F";
        "G", "HE to GE", "C1_HE", "C1_GE", "G";
        "1", "BIP to BG2", "C0_BIP", "C2_BG", "BG2_energy";
        "2", "BG2 to HG2", "C2_BG", "C2_HG", "HG2";
        "3", "BG2 to its half-bound F", "C2_BG", "C2_FG_H", "FG2_H";
        "4", "HG2 to C1's BG", "C1_BG", "C2_HG", "HG2_end";
        "5", "HG2 to GG2", "C2_HG", "C2_GG", "GG2";
        "6", "GG2 to FG2", "C2_FG_L", "C2_GG", "FG2_L";
        "7", "BG2 to the fast loop of bounds", "C2_BG", "C2_BG_H", "BG2_H";
        "8", "fast loop to FG2_H", "C2_BG_H", "C2_FG_H", "FG2_H_end";
        "9", "FG2 to the fast gallop GG2_H", "C2_FG_L", "C2_GG_H", "GG2_H";
        "10", "HG2 back to BG2", "C2_BG", "C2_HG", "HG2_return";
        "11", "FG2_H back to BG2", "C2_BG", "C2_FG_H", "FG2_H_return"];
    links = array2table(rows, 'VariableNames', ...
        {'mark', 'link', 'parent', 'daughter', 'reference'});
    links.continuum = str2double(extractBetween(links.daughter, 2, 2));
end

function [speeds, energies, statuses] = MeasureLinks(edges, links, setInfo)
    speeds = NaN(height(links), 1);
    energies = NaN(height(links), 1);
    statuses = strings(height(links), 1);
    params = setInfo.params;
    links.daughter(links.mark == "2" | links.mark == "10") = params.c2.HG2_lowId;
    links.daughter(links.mark == "4") = params.c2.HG2_highId;
    links.parent(links.mark == "5") = params.c2.HG2_highId;
    links.parent(links.mark == "6") = params.c2.FG2_L_parent;
    for k = 1:height(links)
        link = links(k, :);
        target = JunctionReference(link, params);
        if isempty(target) || isnan(target), continue; end

        if any(link.mark == ["10", "11"])
            if ~isfinite(target), continue; end
            daughter = BranchPath(params, link.daughter);
            if daughter == "", continue; end
            results = LoadTreeBranch(fullfile(setInfo.folder, daughter), 'CompareTrees');
            adm = ContactAdmissibility(results(:, end));
            assert(adm.valid && isfinite(adm.energy), 'CompareTrees:InvalidEndpoint', ...
                'Cannot measure the last column of %s.', daughter);
            speeds(k) = adm.meanSpeed;
            energies(k) = adm.energy;
            statuses(k) = "end";
            continue;
        end

        parent = BranchPath(params, link.parent);
        daughter = BranchPath(params, link.daughter);
        if parent == "" || daughter == "", continue; end
        [pair, pairSpeeds, apexHeights, pairEnergies] = MeasureEdges( ...
            edges, setInfo.folder, parent, daughter, 'CompareTrees');
        if isempty(pair), continue; end

        values = pairSpeeds;
        if link.mark == "0"
            values = apexHeights;
        elseif link.mark == "1"
            values = pairEnergies;
        end
        [~, match] = min(abs(values - target));
        speeds(k) = pairSpeeds(match);
        energies(k) = pairEnergies(match);
        statuses(k) = pair.status(match);
    end
end

function branchPath = BranchPath(params, branchId)
    branchPath = "";
    branchFile = FindBranch(branchId, params);
    if branchFile ~= ""
        branchPath = extractBefore(branchId, "_") + "/" + FileLeaf(branchFile);
    end
end

function target = JunctionReference(link, params)
    if link.mark == "0"
        target = params.pipHeight;
    elseif link.continuum == 1
        target = params.junctions.(link.reference);
    else
        target = params.c2.(link.reference);
    end
end

function formatted = FormatValues(values, present)
    formatted = strings(size(values));
    formatted(present) = compose('%.4f', values(present));
    formatted(formatted == "-0.0000") = "0.0000";
end
