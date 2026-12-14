function e2inspect()
% Print the E2 down-trace ends and evaluations, and the stopped corner point.
out = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Event_Maps/J_ll';
S = load(fullfile(out, 'E2_curve_down.mat'));
disp(fieldnames(S));
f = fieldnames(S); c = S.(f{1});
if isstruct(c), disp(fieldnames(c)); end
if isfield(c, 'message'), fprintf('status %s | %s\n', c.status, c.message); end
for k = 1:numel(c.ends)
    for side = ["lo", "hi"]
        e = c.ends(k).(side); i = e.info;
        fprintf('pt %d %s J=%.8g ll=%.8g g=%+g out=%s cross=%.4f min=%.4f max=%.4f end=%.4f cols=%d flag=%s\n', ...
            k, side, e.Para(3), e.Para(4), e.g, i.outcome, i.crossingSpeed, i.minSpeed, i.maxSpeed, i.endSpeed, i.columns, i.flag);
    end
end
disp(c.evaluations);
P = load(fullfile(out, 'E2_points.mat')); f = fieldnames(P); p = P.(f{1});
disp(class(p)); if istable(p), disp(p.Properties.VariableNames); end
if isstruct(p), disp(fieldnames(p)); end
end
