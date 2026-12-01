function token = FileValueToken(value)
%FILEVALUETOKEN A parameter value as written in file and folder names.
%   TOKEN = FileValueToken(VALUE) writes VALUE with up to 12 significant
%   digits ('%.12g') without a decimal point or a minus sign, which do not
%   belong in file names: the point becomes 'p', a minus 'n', the '+' of an
%   exponent is dropped:
%       2 -> '2'   2.5 -> '2p5'   -0.5 -> 'n0p5'   1e-5 -> '1en05'
%   Every name that carries a parameter value uses it (BranchFileName,
%   the GUI's suggested names, 2D-scan run folders); FileTokenValue reads
%   a token back.

    token = strrep(sprintf('%.12g', value), '+', '');
    token = strrep(token, '.', 'p');
    token = strrep(token, '-', 'n');
end
