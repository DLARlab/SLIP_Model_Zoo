function p5b2_fold4()
%P5B2_FOLD4 Energy and speed around the six set 4 crossing failures (read-only).
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/10_20_2/S1';
checks = {'GE0_10_20_2', 126:137; 'APC2_10_20_2', 329:340; 'APC2_10_20_2', 481:490; ...
          'PC_10_20_2_dup3', 249:260; 'PC_10_20_2_dup5', 377:386; 'PC_10_20_2_dup6', 355:364};
for c = 1:size(checks, 1)
    B = load(fullfile(root, [checks{c, 1} '.mat']));
    fprintf('\n%s\n  col   energy            dx         T\n', checks{c, 1});
    for col = checks{c, 2}
        x = B.results(:, col);
        adm = ContactAdmissibility(x);
        fprintf('  %3d  %.10f  %.6f  %.6f\n', col, adm.energy, x(1), x(22));
    end
end
end
