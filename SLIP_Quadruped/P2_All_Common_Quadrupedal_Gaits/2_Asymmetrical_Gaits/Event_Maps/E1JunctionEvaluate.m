function [g, state, info] = E1JunctionEvaluate(state, Para)
%E1JUNCTIONEVALUATE Track the BIP to BG2 junction and measure its push margin.
%   [G, STATE, INFO] = E1JunctionEvaluate(STATE, PARA) carries the crossing in
%   STATE to the parameters PARA and returns the push margin G and the
%   updated STATE on success. INFO records the status, energy, period,
%   limiting leg and phase, mean speed, elapsed seconds and tracking info.
%   A failed evaluation returns NaN for G and preserves the input STATE.
%
%   See also E1JunctionState, TrackCrossing_Quadruped_v2, ContactMargins_Quadruped_v2.

    started = tic;
    cfg = EventMapSettings();
    [tracked, track] = TrackCrossing_Quadruped_v2(state, Para, cfg.track);
    g = NaN;
    info = struct('status', track.status, 'energy', NaN, 'period', NaN, ...
        'leg', NaN, 'phase', NaN, 'meanSpeed', NaN, 'seconds', NaN, 'track', track);
    if strcmp(track.status, 'ok')
        m = ContactMargins_Quadruped_v2(tracked.Zc, Para);
        if m.valid
            g = m.pull;
            state = tracked;
            info.energy = state.energy;
            info.period = state.Zc(22);
            info.leg = m.pullLeg;
            info.phase = m.phase;
            info.meanSpeed = m.meanSpeed;
        else
            info.status = 'margin-failed';
        end
    end
    info.seconds = toc(started);
end
