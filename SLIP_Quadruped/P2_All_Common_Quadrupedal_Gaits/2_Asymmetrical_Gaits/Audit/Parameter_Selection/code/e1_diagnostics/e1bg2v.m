function e1bg2v()
% E1 via BG2 at small fixed speed: carry along J at ll 0.80 and ll 0.70; push margin and distance to BIP.
o = optimset('Algorithm','levenberg-marquardt','Display','off','TolFun',1e-12,'TolX',1e-12,'MaxIter',400,'MaxFunEvals',20000);
G = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/';
for c = {{'10_20_1_ll0p8', 'C2/C2_BG2_10_20_1_ll0p8.mat', 1.0:0.01:1.12}, {'10_20_0p85_ll0p7', 'C2/C2_BG2_10_20_0p85_ll0p7.mat', 0.85:0.02:1.09}}
    c = c{1}; r = load([G c{1} '/' c{2}]); R = r.results; a = ContactAdmissibility(R);
    fprintf('\n%s: BG2 %d cols, speed at col 1..3 %s\n', c{1}, size(R,2), mat2str(a.meanSpeed(1:3), 3));
    for v = [0.01 0.02]
        [~, k] = min(abs(a.meanSpeed - v)); Z = R(1:22, k); P = R(23:29, k);
        for J = c{3}
            P(3) = J; [Z, f] = fsolve(@(z) Res(z, P, v), Z, o);
            m = ContactMargins_Quadruped_v2(Z, P); ad = ContactAdmissibility([Z; P]);
            % nearest in-place orbit at the same energy
            [Zb, fb] = fsolve(@(z) InPl(z, P, ad.energy), Z, o); mb = ContactMargins_Quadruped_v2(Zb, P);
            fprintf('v %.2f J %.3f: res %.1e g %+.3e leg %d ph %.3f E %.6f | in-place res %.1e dist %.3g g %+.3e leg %d ph %.3f\n', v, J, norm(f, inf), m.pull, m.pullLeg, m.phase, ad.energy, norm(fb, inf), norm(Zb(1:21) - Z(1:21)), mb.pull, mb.pullLeg, mb.phase);
        end
    end
end
end
function r = Res(z, P, v)
c = ContactAdmissibility([z; P]); r = [reshape(Quadrupedal_ZeroFun_v2(z, P, 'skipSolve'), [], 1); c.meanSpeed - v];
end
function r = InPl(z, P, E)
c = ContactAdmissibility([z; P]); r = [reshape(Quadrupedal_ZeroFun_v2(z, P, 'skipSolve'), [], 1); c.meanSpeed; c.energy - E];
end
