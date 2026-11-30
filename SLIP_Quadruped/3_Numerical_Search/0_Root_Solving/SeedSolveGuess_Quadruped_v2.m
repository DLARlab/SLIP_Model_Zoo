function [Xguess, ParaGuess, guessMode] = SeedSolveGuess_Quadruped_v2(baseSeed, candidate)
%SEEDSOLVEGUESS_QUADRUPED_V2 Starting point for solving a perturbed or edited seed.
%   [XGUESS, PARAGUESS, GUESSMODE] = SeedSolveGuess_Quadruped_v2(BASESEED, CANDIDATE)
%   takes the selected seed BASESEED and its predicted version CANDIDATE
%   (structs with X 22x1 and Para 7x1; timings are wrapped and parameters
%   bounded first) and returns the guess for SolvePeriodicOrbit_Quadruped_v2:
%       "Predicted"              the candidate, if the residual
%                                Quadrupedal_ZeroFun_v2 is finite there;
%       "Selected seed restart"  otherwise the parameters of BASESEED with
%                                its states shifted by one random offset in
%                                (-0.01, 0.01) (up to 12 draws of rand), or
%                                BASESEED itself.
%   Throws when the residual is not finite at any of these.

    baseX = EventTimingRegulation(baseSeed.X(:));
    basePara = EnforcePositiveParameters_Quadruped_v2(baseSeed.Para(:));
    Xguess = EventTimingRegulation(candidate.X(:));
    ParaGuess = EnforcePositiveParameters_Quadruped_v2(candidate.Para(:));
    guessMode = "Predicted";

    if ResidualFinite(Xguess, ParaGuess)
        return;
    end

    guessMode = "Selected seed restart";
    ParaGuess = basePara;
    for attempt = 1:12
        Xtry = EventTimingRegulation(baseX + (rand - 0.5) * 0.02);
        if ResidualFinite(Xtry, ParaGuess)
            Xguess = Xtry;
            return;
        end
    end

    if ResidualFinite(baseX, basePara)
        Xguess = baseX;
        return;
    end

    error(['Objective function is undefined at the predicted seed and the selected seed. ' ...
        'Reduce the noise level or retune the seed entries.']);
end

function tf = ResidualFinite(Xguess, ParaGuess)
    try
        residual = Quadrupedal_ZeroFun_v2(EventTimingRegulation(Xguess(:)), ...
            EnforcePositiveParameters_Quadruped_v2(ParaGuess(:)), 'skipSolve');
        tf = all(isfinite(residual));
    catch
        tf = false;
    end
end
