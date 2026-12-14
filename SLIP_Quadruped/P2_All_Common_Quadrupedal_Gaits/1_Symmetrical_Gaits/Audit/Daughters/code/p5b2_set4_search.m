function p5b2_set4_search()
%P5B2_SET4_SEARCH Phase 5a searches on set 4's 5b.2 branches that are not in-place paces.
set = '10_20_2';
calls = {
    {"S1/GE0_10_20_2.mat", "S1/GG0_10_20_2.mat"}, struct()
    {"S1/APC2_10_20_2.mat"}, struct('Indices', 1:690)
    {"S1/PC_10_20_2_dup2.mat", "S1/PC_10_20_2_dup3.mat", "S1/PC_10_20_2_dup4.mat", ...
     "S1/PC_10_20_2_dup5.mat", "S1/PC_10_20_2_dup6.mat", "S1/PC_10_20_2_dup7.mat", ...
     "S1/PC_10_20_2_dup8.mat"}, struct()
    {"S0/ATRIP1_10_20_2.mat", "S0/APCIP0_10_20_2.mat", "S0/APCIPG2_10_20_2.mat", ...
     "S0/APCIPG2_10_20_2_dup2.mat", "S0/APCIPG2_10_20_2_dup3.mat", "S0/APCIPE2_10_20_2.mat", ...
     "S0/APCIPE2_10_20_2_dup2.mat", "S0/APCIPE2_10_20_2_dup3.mat", "S0/APCIPE2_10_20_2_dup4.mat", ...
     "S0/APCIPE2_10_20_2_dup5.mat"}, struct()};
for k = 1:size(calls, 1)
    t = tic;
    BuildSymDaughters(set, string(calls{k, 1}), calls{k, 2});
    fprintf('call %d seconds %.1f\n', k, toc(t));
end
end
