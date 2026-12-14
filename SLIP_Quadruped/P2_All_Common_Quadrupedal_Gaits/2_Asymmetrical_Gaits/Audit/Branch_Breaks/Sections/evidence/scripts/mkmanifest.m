function mkmanifest(label)
%MKMANIFEST Merge the per-part manifests of MKSECTIONS and add the live-break columns.
%   Reads scratch sec/manifest_<label>_<part>.csv, adds for each copy the number and
%   columns of live breaks (PoincareSectionCheck), then writes manifest.csv next to
%   the copies in Audit/Branch_Breaks/Sections/<label>.
S = '/private/tmp/claude-501/s/053586006042/scratchpad';
A = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits';
lab = strrep(label, '/', '_');
root = fullfile(A, 'Audit', 'Branch_Breaks', 'Sections', lab);
lines = {};
for part = 1:2
    t = strtrim(splitlines(fileread(fullfile(S, 'sec', sprintf('manifest_%s_%d.csv', lab, part)))));
    lines = [lines; t(~cellfun(@isempty, t))]; %#ok<AGROW>
end
files = cellfun(@(l) extractBefore(l, ','), lines, 'UniformOutput', false);
[files, o] = sort(files); lines = lines(o);
fid = fopen(fullfile(root, 'manifest.csv'), 'w');
fprintf(fid, ['file,N,shifted,canonical,polish_failed,integration_failed,max_residual_before,' ...
    'max_residual_after,n_residual_above_1e-9,apex_breaks,breaks_state,breaks_body,' ...
    'reset_crossings,R1_failures,tied_columns,no_flight_columns,min_abs_rate,seconds,' ...
    'breaks_live,live_break_columns,polish_failed_columns,state_break_columns\n']);
for f = 1:numel(files)
    L = load(fullfile(root, files{f}), 'section_check', 'section_info');
    T = L.section_check; st = {L.section_info.status};
    bl = find(T.break_live(:).'); bs = find(T.break_state(:).');
    pf = find(strcmp(st, 'polish-failed'));
    fprintf(fid, '%s,%d,"%s","%s","%s"\n', lines{f}, numel(bl), Cols(bl), Cols(pf), Cols(bs));
    fprintf('%-58s live %d [%s] | polish-failed [%s]\n', files{f}, numel(bl), Cols(bl), Cols(pf));
end
fclose(fid);
end
function s = Cols(c)
s = strjoin(arrayfun(@num2str, c, 'UniformOutput', false), ' ');
end
