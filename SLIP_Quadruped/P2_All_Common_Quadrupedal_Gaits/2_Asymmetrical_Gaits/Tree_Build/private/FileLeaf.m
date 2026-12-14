function leaf = FileLeaf(fileName)
%FILELEAF Return the file name and extension without its folder.
    [~, stem, ext] = fileparts(string(fileName));
    leaf = stem + ext;
end
