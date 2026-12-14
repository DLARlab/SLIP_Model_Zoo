function tpencil(cases)
%TPENCIL Section-free Floquet multipliers from the timing-formulation pencil (A,B).
%   At fixed T, with F = [foot heights at E (8 rows); X(0) - X(T) (13 rows)]:
%   A = [I - dPer/dX, -dPer/dE; dEv/dX, dEv/dE], B = blkdiag(I13, 0_8).
%   eig(A,B) gives the time-T monodromy multipliers: the 7 nontrivial ones,
%   lambda = 1 twice (flow and energy), zeros for dead columns, Inf for the event rows.
A0 = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits';
for c = 1:size(cases, 1)
    file = cases{c, 1}; cols = cases{c, 2};
    L = load(fullfile(A0, file), 'results'); R = L.results;
    [fd, nm] = fileparts(file);
    fl = fullfile(A0, fd, '_Floquet', [nm '_floquet.mat']);
    F = struct('indices', [], 'accepted', [], 'multipliers', []);
    if exist(fl, 'file'), F = load(fl, 'floquet_results'); F = F.floquet_results; end
    fprintf('\n===== %s\n', nm);
    for j = cols
        t0 = tic;
        [mu, nfin, cond1, sv] = Pencil(R(1:22, j), R(23:29, j));
        k = find(F.indices == j, 1); la = [];
        if ~isempty(k) && F.accepted(k), la = F.multipliers(:, k); end
        nt = mu; [~, i1] = min(abs(nt - 1)); nt(i1) = [];          % drop the flow multiplier
        d = NaN; if ~isempty(la), d = SetDistance(la, nt); end
        [~, o] = sort(abs(nt), 'descend');
        fprintf('col %5d | finite nonzero %d | |A-B| null check %.1e | max|lam| %8.3f vs apex %8.3f | dist %.1e | %.1fs\n', ...
            j, nfin, cond1, max(abs(nt)), MaxAbs(la), d, toc(t0));
        fprintf('      pencil: %s\n', Fmt(nt(o(1:min(4,end)))));
        if ~isempty(la), [~, o2] = sort(abs(la), 'descend');
            fprintf('      apex:   %s\n', Fmt(la(o2(1:4)))); end
    end
end
end
function [mu, nfin, nullchk, sv] = Pencil(Z, Para)
X = Z(1:13); E = Z(14:22);
f0 = Res(X, E, Para); m = numel(f0);
J = zeros(m, 21);
for i = 1:21
    if i <= 13, h = 1e-6*max(1, abs(X(i))); Xp = X; Xm = X; Xp(i) = X(i) + h; Xm(i) = X(i) - h;
        J(:, i) = (Res(Xp, E, Para) - Res(Xm, E, Para))/(2*h);
    else, e = i - 13; h = 1e-6*max(1, abs(E(9))); Ep = E; Em = E; Ep(e) = E(e) + h; Em(e) = E(e) - h;
        J(:, i) = (Res(X, Ep, Para) - Res(X, Em, Para))/(2*h);
    end
end
Jev = J(1:8, :); Jper = J(end-12:end, :);
A = [eye(13) - Jper(:, 1:13), -Jper(:, 14:21); Jev];
B = blkdiag(eye(13), zeros(8));
lam = eig(A, B);
mu = lam(isfinite(lam) & abs(lam) > 1e-6 & abs(lam) < 1e8);
nfin = numel(mu);
sv = svd(A - B);
nullchk = sv(end)/sv(1);
end
function r = Res(X, E, Para)
r = Quadrupedal_ZeroFun_v2(X.', E.', Para.', 'skipSolve'); r = r(:);
r = [r(1:8); r(end-12:end)];
end
function m = MaxAbs(l), if isempty(l), m = NaN; else, m = max(abs(l)); end, end
function d = SetDistance(a, b)
a = a(:); b = b(:); d = 0;
for i = 1:numel(a)
    [m, k] = min(abs(b - a(i))); d = max(d, m/max(1, abs(a(i)))); b(k) = Inf;
end
end
function s = Fmt(z)
s = ''; for i = 1:numel(z), s = [s sprintf('%.4f%+.4fi  ', real(z(i)), imag(z(i)))]; end %#ok<AGROW>
end
