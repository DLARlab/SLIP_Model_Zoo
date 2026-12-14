function p5a_pipc3()
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/10_20_1_ll0p8';
PC = load(fullfile(root, 'S1', 'PC_10_20_1_ll0p8.mat'));
IP = load(fullfile(root, 'S0', 'PCIP_10_20_1_ll0p8.mat'));
fprintf('PC columns 1-12: dx / y / T\n');
disp(PC.results([1 2 22], 1:12));
fprintf('PCIP columns 90-93 and 103-106: y / T\n');
disp(IP.results([2 22], [90:93 103:106]));
D = load(fullfile(root, 'S0', '_Rays', 'PC-W_10_20_1_ll0p8.mat'), 'results');
r = D.results;
fprintf('ray PC-W (crossing 91-92), every 5th column: dx / y / T\n');
disp(r([1 2 22], 1:5:end));
end
