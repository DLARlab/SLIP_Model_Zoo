function Rm = MirrorOrbit(R)
%MIRRORORBIT The mirror image (x -> -x) of periodic solutions.
%   RM = MirrorOrbit(R) maps each column of R (22xN, or 29xN with the
%   parameters) to the orbit seen in a mirror across the vertical plane:
%   the body moves the other way (dx -> -dx, phi -> -phi, dphi -> -dphi)
%   and the hind and fore legs exchange roles with negated angles
%   (BL <- FL, FL <- BL, BR <- FR, FR <- BR; alpha, dalpha -> -alpha,
%   -dalpha; event times exchanged the same way). For a hind/fore symmetric
%   body (lb = 0.5, krl = 1, osa = 0) the mirror of a solution is a
%   solution (checked 2026-12-01 on eight P2 branches, residual <= 2.5e-8):
%   a backward orbit is the forward orbit of its mirror, with the F and H
%   patterns exchanged. The parameter rows are copied.
%
%   See also ContactAdmissibility, RegulateBranchFolder.

    Rm = R;
    Rm(1,:) = -R(1,:);                                       % dx
    Rm(4:5,:) = -R(4:5,:);                                   % phi, dphi
    Rm(6:7,:) = -R(8:9,:);     Rm(8:9,:) = -R(6:7,:);        % BL <- FL, FL <- BL
    Rm(10:11,:) = -R(12:13,:); Rm(12:13,:) = -R(10:11,:);    % BR <- FR, FR <- BR
    Rm(14:15,:) = R(16:17,:);  Rm(16:17,:) = R(14:15,:);     % event times, same exchange
    Rm(18:19,:) = R(20:21,:);  Rm(20:21,:) = R(18:19,:);
end
