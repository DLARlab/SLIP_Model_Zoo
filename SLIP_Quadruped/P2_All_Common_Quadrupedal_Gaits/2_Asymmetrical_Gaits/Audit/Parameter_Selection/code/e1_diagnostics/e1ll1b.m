function e1ll1b()
% ll 1 from below: (J 1.0, ll 0.80) -> ll 1.0 at J 1.0 (no sign change expected), then J rising at ll 1.
cfg = EventMapSettings(); b = cfg.bracket; b.Verbose = true;
s0 = E1StartState('10_20_1_ll0p8'); P0 = s0.Para;
e4 = zeros(7,1); e4(4) = 1; e3 = zeros(7,1); e3(3) = 1;
r1 = BracketEvent_Quadruped_v2(@E1Evaluate, s0, @(s) P0 + s*e4, 0.2, b);
fprintf('ll leg: %s, failedAt %.4g\n', r1.status, r1.failedAt);
if ~strcmp(r1.status, 'no-sign-change'), save('/private/tmp/claude-501/s/958974890817/scratchpad/e1ll1b.mat', 'r1'); return; end
s1 = r1.lo.state; P1 = s1.Para; fprintf('at J %.3f ll %.3f g %.3e\n', P1(3), P1(4), r1.lo.g);
r2 = BracketEvent_Quadruped_v2(@E1Evaluate, s1, @(s) P1 + s*e3, 0.6, b);
fprintf('J leg at ll 1: %s, event J %.6f, bracket %.6f..%.6f, failedAt %.4g\n', r2.status, r2.ParaEvent(3), P1(3)+r2.lo.s, P1(3)+r2.hi.s*~isempty(r2.hi), r2.failedAt);
save('/private/tmp/claude-501/s/958974890817/scratchpad/e1ll1b.mat', 'r1', 'r2');
end
