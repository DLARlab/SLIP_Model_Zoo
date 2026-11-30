function [X, info] = SolvePeriodicOrbit_Quadruped_v2(Xguess, Para, numOPTS)
%SOLVEPERIODICORBIT_QUADRUPED_V2 Solve for one periodic orbit from a guess.
%   [X, INFO] = SolvePeriodicOrbit_Quadruped_v2(XGUESS, PARA, NUMOPTS) runs
%   fsolve on Quadrupedal_ZeroFun_v2(X, PARA, 'skipSolve') from XGUESS
%   (22x1: states 1-13, event timings 14-22) with the optimset options
%   NUMOPTS (default RootSolverOptions_Quadruped_v2()). The event timings of
%   the guess and of the solution X are wrapped by EventTimingRegulation.
%   INFO holds
%       fval          residual returned by fsolve
%       exitflag      fsolve exit flag
%       output        fsolve output
%       residualNorm  ResidualNorm_Quadruped_v2(fval)
%       accepted      exitflag > 0 and SolutionAccepted_Quadruped_v2(fval, X)
%   A failed solve does not throw: check INFO.accepted.
%
%   Example (a seed with 1 % noise on the states):
%       Xg = EventTimingRegulation(PerturbSeed_Quadruped_v2(X0, 1, 'Percent'));
%       [X, info] = SolvePeriodicOrbit_Quadruped_v2(Xg, Para);

    if nargin < 3 || isempty(numOPTS)
        numOPTS = RootSolverOptions_Quadruped_v2();
    end
    [X, fval, exitflag, output] = fsolve(@(Z) Quadrupedal_ZeroFun_v2(Z, Para, 'skipSolve'), ...
        EventTimingRegulation(Xguess(:)), numOPTS);
    X = EventTimingRegulation(X);
    info = struct('fval', fval, ...
        'exitflag', exitflag, ...
        'output', output, ...
        'residualNorm', ResidualNorm_Quadruped_v2(fval), ...
        'accepted', exitflag > 0 && SolutionAccepted_Quadruped_v2(fval, X));
end
