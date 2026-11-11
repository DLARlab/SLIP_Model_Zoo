function result=ForeHindReflectionRegression_v3()
root=fileparts(fileparts(mfilename('fullpath')));addpath(root);V3AddPaths_v3(root);
p=[10;10;20;20;1;1;0;0;2;.5];s=QuadrupedSchema_v3.shared();flow=ContinuousDynamics_v3(s);reset=ResetMap_v3(s);
x=[0;3;1.2;.2;.07;.03;.2;.4;.2;.4;-.3;.5;-.3;.5];q=false(4,1);maximum=0;resetError=0;
for mask=0:15
 q=logical(bitget(mask,1:4).');xq=QuadrupedPhysicalChart_v3.retract(x,q,p);
 [a,b,c]=ForeHindReflection_v3(xq,q,p);[xx,qq,pp]=ForeHindReflection_v3(a,b,c);
 assert(isequal(xx,xq)&&isequal(qq,q)&&isequal(pp,p));
 f=flow.evaluate(0,xq,q,p);fr=flow.evaluate(0,a,b,c);
 % The derivative of the linear state action is its action on a tangent.
 rf=f;rf([1 2 5 6])=-f([1 2 5 6]);perm=[3 4 1 2];
 rf(s.Leg.AngleIndices)=-f(s.Leg.AngleIndices(perm));rf(s.Leg.RateIndices)=-f(s.Leg.RateIndices(perm));
 maximum=max(maximum,norm(fr-rf,inf));
 for leg=1:4
   newLeg=find(perm==leg);
   rate=reset.projectedAngularRate(xq,leg,p);rr=reset.projectedAngularRate(a,newLeg,c);
   resetError=max(resetError,abs(rate+rr));
 end
end
assert(maximum<1e-11&&resetError<1e-12);
% Guard equality follows explicitly from h'=h and theta'=-theta.
e=s.expandParameters(p);[a,~,~]=ForeHindReflection_v3(x,q,p);perm=[3 4 1 2];
g=x(3)+e.s*sin(x(5))-e.l_0.*cos(x(5)+x(s.Leg.AngleIndices));
gr=a(3)+e.s*sin(a(5))-e.l_0.*cos(a(5)+a(s.Leg.AngleIndices));
assert(norm(gr-g(perm),inf)<1e-14);
result=struct('passed',true,'mode_cases',16,'maximum_flow_error',maximum,'maximum_reset_rate_error',resetError,'guard_error',norm(gr-g(perm),inf), ...
    'scope','Numerical algebraic covariance controls; mathematical identity requires matched parameters under the declared permutation. Not ancestry.');
disp(result);
end
