function e2rec()
% e2rec: fields of the stored critical record and the zero-step Zc change at 10_20_1_ll0p8.
T = '/private/tmp/claude-501/s/958974890817/scratchpad';
f = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/10_20_1_ll0p8/C2/_Floquet/C2_BG2_10_20_1_ll0p8_critical.mat';
s = load(f); cr = s.critical;
fprintf('critical fields: %s\n', strjoin(fieldnames(cr)', ' '));
m = arrayfun(@(e) isequal(e.columns(:).', [155 156]), cr);
e = cr(m);
fprintf('record fields: %s\n', strjoin(fieldnames(e.record)', ' '));
if isfield(e.record, 'type'), fprintf('record.type %s\n', e.record.type); end
p = load(fullfile(T, 'e2', 'proto_A.mat')); st = p.out(1).state;
fprintf('zero-step |dZc(1:21)| %.3g, |dZc(22)| %.3g, |dEnergy| %.3g\n', norm(st.Zc(1:21) - e.Zc(1:21)), abs(st.Zc(22) - e.Zc(22)), abs(st.energy - ContactAdmissibility([e.Zc(:); e.Para(:)]).energy));
r = p.out(1).R; fprintf('saved R %dx%d, proto file %.1f MB\n', size(r), dir(fullfile(T,'e2','proto_A.mat')).bytes/1e6);
end
