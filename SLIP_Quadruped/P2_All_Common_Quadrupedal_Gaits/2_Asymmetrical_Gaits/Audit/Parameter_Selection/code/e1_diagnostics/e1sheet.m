% e1sheet: does a long carry jump BG2's speed-0.01 orbit to another solution? (ll 0.70 -> 0.80)
here = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Event_Maps/J_ll';
a = load(fullfile(here, 'E1_path_ll0p70.mat')); A = a.result.lo.state;
b = load(fullfile(here, 'E1_path_ll0p80.mat')); B = b.result.lo.state;
cfg = EventMapSettings(); o = cfg.speedTrack;
T1 = [1.0341; 0.7685]; T2 = [1.0437; 0.797]; T3 = [1.034; 0.80];
show = @(tag, st, info) fprintf('%-28s J %.5f ll %.5f | %s | g %+.3e | E %.6f | T %.6f | jump %.4f\n', ...
    tag, st.Para(3), st.Para(4), info.status, Margin(st), Energy(st), st.Z(22), info.jump);
% 1. small steps (0.005) from A through T1, T2, T3
st = A; legs = {T1, T2, T3}; names = {'T1','T2','T3'}; small = struct();
for i = 1:3
    p0 = st.Para(3:4); n = max(1, ceil(norm(legs{i} - p0)/0.005));
    for j = 1:n
        P = st.Para; P(3:4) = p0 + j/n*(legs{i} - p0);
        [st2, info] = TrackFixedSpeed_Quadruped_v2(st, P, o);
        if ~strcmp(info.status, 'ok'), show(sprintf('small step %s %d/%d FAIL', names{i}, j, n), st, info); break; end
        st = st2;
    end
    show(['small steps to ' names{i}], st, info); small.(names{i}) = st;
end
% 2. from B (the ll 0.80 path) directly to T3 and T2
for i = [3 2]
    P = B.Para; P(3:4) = legs{i};
    [st, info] = TrackFixedSpeed_Quadruped_v2(B, P, o); show(['from ll0.80 path to ' names{i}], st, info);
end
% 3. from the small-step T1 state straight to T2, as the tracer did, with 2, 4 and 8 carry steps
for cs = [2 4 8]
    oc = o; oc.CarrySteps = cs; P = small.T1.Para; P(3:4) = T2;
    [st, info] = TrackFixedSpeed_Quadruped_v2(small.T1, P, oc); show(sprintf('T1 -> T2, %d carry steps', cs), st, info);
end
function g = Margin(st), m = ContactMargins_Quadruped_v2(st.Z, st.Para); g = m.pull; end
function E = Energy(st), m = ContactMargins_Quadruped_v2(st.Z, st.Para); E = m.energy; end
