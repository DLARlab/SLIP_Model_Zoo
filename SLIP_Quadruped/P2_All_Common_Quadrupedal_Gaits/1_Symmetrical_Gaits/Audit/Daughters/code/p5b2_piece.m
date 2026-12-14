function p5b2_piece(file)
% Print the content of a saved _exit<k> or _junction<k> piece.
d = load(['P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/' file]);
fprintf('%s\n fields: %s\n', file, strjoin(fieldnames(d)', ', '));
names = fieldnames(d);
for k = 1:numel(names)
    v = d.(names{k});
    if isnumeric(v) && ~isscalar(v), fprintf(' %s: %s\n', names{k}, mat2str(size(v)));
    elseif isstruct(v), fprintf(' %s (struct): %s\n', names{k}, strjoin(fieldnames(v)', ', '));
    else, fprintf(' %s: %s\n', names{k}, strjoin(string(v(:))', ' ')); end
end
if isfield(d, 'results') || isfield(d, 'piece')
    if isfield(d, 'results'), R = d.results; else, R = d.piece; end
    if isstruct(R) && isfield(R, 'results'), R = R.results; end
    if isnumeric(R) && size(R, 1) >= 29
        sp = R(1, :); E = [];
        fprintf(' columns %d, speed dx [%g, %g], T [%g, %g]\n', size(R, 2), min(sp), max(sp), min(R(22,:)), max(R(22,:)));
        idx = unique([1, round(size(R,2)/2), size(R,2)]);
        for c = idx
            [label, ~] = Gait_Identification(R(:, c));
            fprintf('  col %d label %s dx %g\n', c, string(label), R(1, c));
        end
    end
end
end
