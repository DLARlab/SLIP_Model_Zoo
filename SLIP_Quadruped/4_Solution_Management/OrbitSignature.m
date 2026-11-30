function [sig, info] = OrbitSignature(results)
%ORBITSIGNATURE Phase-invariant signature of each periodic solution.
%   SIG = OrbitSignature(RESULTS) returns a 23xN matrix for a 29xN branch:
%       rows  1:7   Para
%       row   8     log(T), T = stride period
%       row   9     log(H), H = conserved torso energy
%                   (dx^2+dy^2)/2 + J*dphi^2/2 + y + stance spring energy
%       rows 10:23  cos and sin of the other 7 event phases relative to
%                   back-left touchdown
%   Every entry is unchanged when the same orbit is written at another
%   phase, and every entry varies smoothly along a branch. (Model states at
%   an event are avoided on purpose: they jump when two events nearly
%   coincide.) Same-orbit columns of the P2 road map lie within 5e-4 of
%   each other's branch in this space; different orbits are >= 1e-2 apart.
%   [SIG, INFO] also returns INFO.residual, the orbit residual with the
%   apex row r(9) excluded (valid orbits stored off-section pass).
%
%   See also ApexStructure, RegulateBranchFolder.

    N = size(results,2);
    sig = NaN(23, N);
    info = struct('residual', NaN(1,N));
    for j = 1:N
        Z = results(1:22,j); Para = results(23:29,j);
        try
            [~, stride] = ApexStructure(Z, Para);
            P = stride.P(:); Tp = P(9);
            rel = mod(P(2:8) - P(1), Tp)/Tp;
            sig(:,j) = [Para(:); log(Tp); log(stride.energy(1)); cos(2*pi*rel); sin(2*pi*rel)];
            r = stride.residual; r(9) = 0;
            info.residual(j) = norm(r, inf);
        catch
            % leave NaN: the column is reported as unusable
        end
    end
end
