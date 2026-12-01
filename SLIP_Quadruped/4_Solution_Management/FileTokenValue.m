function value = FileTokenValue(token)
%FILETOKENVALUE The value of a FileValueToken token ('2p5' -> 2.5, 'n0p5' -> -0.5).
%   VALUE = FileTokenValue(TOKEN) undoes FileValueToken; NaN when TOKEN is
%   not such a token.

    token = char(string(token));
    if isempty(regexp(token, '^n?\d+(p\d+)?(en?\d+)?$', 'once'))
        value = NaN;
        return;
    end
    value = str2double(strrep(strrep(token, 'p', '.'), 'n', '-'));
end
