function residual = InPlaceResidual(z, P, targetEnergy)
%INPLACERESIDUAL Measure periodic closure, mean speed and optional energy error.
    periodic = Quadrupedal_ZeroFun_v2(z, P, 'skipSolve');
    contact = ContactAdmissibility([z; P]);
    residual = [periodic(:); contact.meanSpeed];
    if ~isempty(targetEnergy)
        residual(end+1, 1) = contact.energy - targetEnergy;
    end
end
