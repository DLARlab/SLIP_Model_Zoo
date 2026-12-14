function mksections(part, nparts, label)
%MKSECTIONS Write every branch file re-anchored at section LABEL, with a check table.
%   Copies go to Audit/Branch_Breaks/Sections/<label>/<same relative path>; the source
%   branch files are not touched. A per-part manifest goes to the scratchpad.
S = '/private/tmp/claude-501/s/053586006042/scratchpad';
A = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits';
files = strtrim(splitlines(fileread(fullfile(S, 'files.txt'))));
files = files(~cellfun(@isempty, files));
files = files(part:nparts:end);
sec = PoincareSection(label);
root = fullfile(A, 'Audit', 'Branch_Breaks', 'Sections', strrep(sec.Label, '/', '_'));
fid = fopen(fullfile(S, 'sec', sprintf('manifest_%s_%d.csv', strrep(sec.Label, '/', '_'), part)), 'w');
for f = 1:numel(files)
    t0 = tic;
    L = load(fullfile(A, files{f}), 'results', 'section_info');
    R = L.results; N = size(R, 2);
    [Rs, info] = PoincareSectionShift(R, sec);
    [chk, sm] = PoincareSectionCheck(Rs, sec);
    st = {info.status};
    ra = [info.residual_after]; rb = [info.residual_before];
    out = fullfile(root, files{f});
    if ~exist(fileparts(out), 'dir'), mkdir(fileparts(out)); end
    results = Rs; section = sec; section_info = info; section_check = chk; %#ok<NASGU>
    source_file = files{f}; source_columns = 1:N; source_section_info = L.section_info; %#ok<NASGU>
    save(out, 'results', 'section', 'section_info', 'section_check', 'source_file', ...
        'source_columns', 'source_section_info');
    fprintf(fid, '%s,%d,%d,%d,%d,%d,%.2e,%.2e,%d,%d,%d,%d,%d,%d,%d,%d,%.3g,%.0f\n', files{f}, N, ...
        nnz(strcmp(st, 'shifted')), nnz(strcmp(st, 'canonical')), nnz(strcmp(st, 'polish-failed')), ...
        nnz(strncmp(st, 'integration-failed', 18)), max(rb), max(ra), nnz(ra > 1e-9), ...
        nnz(BranchBreaks(R)), sm.breaks_state, sm.breaks_body, sm.reset_crossings, ...
        sm.R1_failures, nnz(chk.n_tied > 1), sm.no_flight, min(abs(chk.rate)), toc(t0));
    fprintf('%s %d cols %.0fs\n', files{f}, N, toc(t0));
end
fclose(fid);
% The run of 2026-12-10 had one %d too many in the format above, so its lines were joined;
% they were split again by file name before MKMANIFEST.
end
