function [edges, edgeFile] = ReadEdgeTable(dataFolder, rowId, missingAdvice)
%READEDGETABLE Load the tree CSV with the types used by the checks.

    edgeFile = fullfile(dataFolder, 'bifurcation_tree_edges.csv');
    if nargin < 3
        missingAdvice = '';
    end
    assert(isfile(edgeFile), '%s: Missing edge table %s. %s', rowId, edgeFile, missingAdvice);
    textColumns = {'parent', 'parent_columns', 'daughter', 'status'};
    numericColumns = {'dx', 'energy', 'period'};
    importOptions = detectImportOptions(edgeFile);
    assert(all(ismember([textColumns numericColumns], importOptions.VariableNames)), ...
        '%s: The edge table is missing required columns.', rowId);
    if ismember('evidence', importOptions.VariableNames)
        textColumns{end+1} = 'evidence';
    end
    importOptions = setvartype(importOptions, textColumns, 'string');
    importOptions = setvartype(importOptions, numericColumns, 'double');
    edges = readtable(edgeFile, importOptions);
end
