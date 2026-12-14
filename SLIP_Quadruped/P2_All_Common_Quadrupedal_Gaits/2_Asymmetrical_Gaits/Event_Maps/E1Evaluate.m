function [g, state, info] = E1Evaluate(state, Para)
%E1EVALUATE Track fixed-speed BG2 and measure its push margin.
%   [G, STATE, INFO] = E1Evaluate(STATE, PARA) carries the orbit in STATE
%   to PARA at its fixed mean speed and returns the push margin G and the
%   updated STATE on success. INFO records status, energy, period,
%   limiting leg and phase, mean speed, residual, orbit jump, elapsed
%   seconds and tracking info. On failure G is NaN and STATE is unchanged.
%
%   See also E1StartState, TrackFixedSpeed_Quadruped_v2, ContactMargins_Quadruped_v2.

    started = tic;
    cfg = EventMapSettings();
    [tracked, track] = TrackFixedSpeed_Quadruped_v2(state, Para, cfg.speedTrack);
    g = NaN;
    info = struct('status', track.status, 'energy', NaN, 'period', NaN, ...
        'leg', NaN, 'phase', NaN, 'meanSpeed', NaN, 'residual', track.residual, ...
        'jump', track.jump, 'seconds', NaN, 'track', track);
    if strcmp(track.status, 'ok')
        m = ContactMargins_Quadruped_v2(tracked.Z, tracked.Para);
        if m.valid
            g = m.pull;
            state = tracked;
            info.energy = m.energy;
            info.period = tracked.Z(22);
            info.leg = m.pullLeg;
            info.phase = m.phase;
            info.meanSpeed = m.meanSpeed;
        else
            info.status = 'margin-failed';
        end
    end
    info.seconds = toc(started);
end
