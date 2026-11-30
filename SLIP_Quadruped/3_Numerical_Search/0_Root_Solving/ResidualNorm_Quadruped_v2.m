function resNorm = ResidualNorm_Quadruped_v2(fval)
%RESIDUALNORM_QUADRUPED_V2 Norm of a residual, Inf when it is empty or not finite.
%   RESNORM = ResidualNorm_Quadruped_v2(FVAL) returns norm(FVAL), or Inf when
%   FVAL is empty or its norm is NaN or Inf, so a failed evaluation never
%   passes a "below tolerance" test.

    if isempty(fval)
        resNorm = Inf;
        return;
    end
    resNorm = norm(fval);
    if ~isfinite(resNorm)
        resNorm = Inf;
    end
end
