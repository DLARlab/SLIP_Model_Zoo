function [xr,qr,pr,audit]=ForeHindReflection_v3(x,q,p)
%FOREHINDREFLECTION_V3 Invertible spatial reflection with end-label exchange.
% This is a model action, never a quotient used by periodic acceptance.
s=QuadrupedSchema_v3.shared();x=s.validateState(x);q=s.validateMode(q);p=s.validateParameter(p);
perm=[3 4 1 2];xr=x;xr([1 2 5 6])=-x([1 2 5 6]);
xr(s.Leg.AngleIndices)=-x(s.Leg.AngleIndices(perm));
xr(s.Leg.RateIndices)=-x(s.Leg.RateIndices(perm));qr=q(perm);
pr=p;pr([1 2 3 4 5 6])=p([2 1 4 3 6 5]);pr(7:8)=-p([8 7]);pr(10)=1-p(10);
audit=struct('action','x,vx,phi,dphi change sign; hind/fore exchange; raw alpha/rate change sign', ...
    'leg_permutation',perm,'invertible_involution',true,'fixed_parameter',isequal(pr,p), ...
    'BL_mark_transport','Source BL mark transports to target FL; a new target BL return is independently selected before closure.', ...
    'ancestry_claimed',false);
end
