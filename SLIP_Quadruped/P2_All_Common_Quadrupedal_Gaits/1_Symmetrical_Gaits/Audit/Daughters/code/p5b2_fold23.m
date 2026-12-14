function p5b2_fold23()
%P5B2_FOLD23 Energy around the two new set 2 and set 3 crossing failures (read-only).
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits';
checks = {'10_20_0p85_ll0p7', 'S0', 'APCIPE1_10_20_0p85_ll0p7_dup4', 520:536; ...
          '10_20_1_ll0p8', 'S1', 'PC-W_10_20_1_ll0p8', 138:152};
for c = 1:size(checks, 1)
    B = load(fullfile(root, checks{c, 1}, checks{c, 2}, [checks{c, 3} '.mat']));
    fprintf('\n%s\n  col   energy            dx         T\n', checks{c, 3});
    for col = checks{c, 4}
        x = B.results(:, col);
        adm = ContactAdmissibility(x);
        fprintf('  %3d  %.10f  %.6f  %.6f\n', col, adm.energy, x(1), x(22));
    end
end
end
