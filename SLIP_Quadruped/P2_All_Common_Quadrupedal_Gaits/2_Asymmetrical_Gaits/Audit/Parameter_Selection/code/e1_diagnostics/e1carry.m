function e1carry()
s0 = E1StartState('10_20_0p85_ll0p7'); cfg = EventMapSettings(); o = cfg.track;
a0 = ContactAdmissibility(s0.pair);
for target = [0.86 0.87 0.89]
    X = s0.pair(1:22,:); P0 = s0.Para; Pn = P0; Pn(3) = target;
    for k = 1:2
        Pk = P0 + k/2*(Pn - P0);
        for j = 1:2
            X(:,j) = fsolve(@(z) R(z, Pk, a0.energy(j)), X(:,j), o.numOPTS);
        end
    end
    a = ContactAdmissibility([X; [Pn Pn]]);
    fprintf('J %.2f: residuals %.2g %.2g, speeds %s, energies %s, dist %.3g\n', target, norm(R(X(:,1), Pn, a0.energy(1)), inf), norm(R(X(:,2), Pn, a0.energy(2)), inf), mat2str(a.meanSpeed, 2), mat2str(a.energy, 8), norm(X(:,1)-X(:,2)));
end
end
function r = R(z, P, E)
c = ContactAdmissibility([z; P]);
r = [reshape(Quadrupedal_ZeroFun_v2(z, P, 'skipSolve'), [], 1); c.meanSpeed; c.energy - E];
end
