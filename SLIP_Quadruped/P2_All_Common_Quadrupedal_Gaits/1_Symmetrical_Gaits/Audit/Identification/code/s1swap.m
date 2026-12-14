function s1swap()
L = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Legacy_S1/';
pc = load([L 'Pace_10_20_2.mat']); PC = pc.results; tr = load([L 'Trot_10_20_2.mat']); TR = tr.results;
SW = PC; SW([8 9 12 13], :) = PC([12 13 8 9], :); SW([16 17 20 21], :) = PC([20 21 16 17], :);
c = 200; x = SW(:, c);
[~, k] = min(abs(TR(1,:) - x(1)) + abs(TR(2,:) - x(2)));
fprintf('swapped pace col %d vs trot col %d\n', c, k);
disp([(1:29).' x TR(:,k) PC(:,c)]);
a = ContactAdmissibility(PC(:,c)); b = ContactAdmissibility(TR(:,k)); fprintf('speed %.4f %.4f energy %.4f %.4f\n', a.meanSpeed, b.meanSpeed, a.energy, b.energy);
apc = ContactAdmissibility(PC); atr = ContactAdmissibility(TR);
fprintf('pace E %.3f..%.3f speed %.3f..%.3f | trot E %.3f..%.3f speed %.3f..%.3f\n', min(apc.energy), max(apc.energy), min(apc.meanSpeed), max(apc.meanSpeed), min(atr.energy), max(atr.energy), min(atr.meanSpeed), max(atr.meanSpeed));
% compare in (speed, energy, period) space
[dmin, j] = min(hypot(atr.meanSpeed - a.meanSpeed, atr.energy - a.energy));
fprintf('nearest trot in (speed, energy) to pace col %d: col %d, distance %.3g, period %.5f vs %.5f, phi %.4f vs %.4f\n', c, j, dmin, PC(22,c), TR(22,j), PC(4,c), TR(4,j));
end
