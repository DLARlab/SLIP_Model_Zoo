function solved = SolveInPlace(guess, P, targetEnergy, cfg)
%SOLVEINPLACE Solve a periodic orbit at zero mean speed and optional energy.
    objective = @(z) InPlaceResidual(z, P, targetEnergy);
    solved = fsolve(objective, guess, cfg.solver);
    residualNorm = norm(objective(solved), inf);
    if ~(residualNorm < cfg.residualTolerance)
        error('BuildC0C1:BIPSeedFailed', ...
            'BIP in-place solve gave residual %.3g from seed energy target %s.', ...
            residualNorm, mat2str(targetEnergy));
    end
end
