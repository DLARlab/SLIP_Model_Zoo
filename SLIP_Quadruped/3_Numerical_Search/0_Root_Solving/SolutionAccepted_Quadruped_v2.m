function accepted = SolutionAccepted_Quadruped_v2(fval, X)
%SOLUTIONACCEPTED_QUADRUPED_V2 Whether a solved periodic orbit is accepted.
%   ACCEPTED = SolutionAccepted_Quadruped_v2(FVAL, X) for the residual FVAL
%   of Quadrupedal_ZeroFun_v2 at the solution X (22x1): the residual norm
%   must be below 1e-9, or below 1e-6 when the forward speed X(1) is 15 or
%   more. The fsolve exit flag is checked by the caller
%   (SolvePeriodicOrbit_Quadruped_v2 does both).

    if X(1) < 15
        accepted = norm(fval) < 1e-9;
    else
        accepted = norm(fval) < 1e-6;
    end
end
