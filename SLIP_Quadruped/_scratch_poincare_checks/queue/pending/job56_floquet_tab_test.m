rootQ = '/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped';
p0 = path;
addpath(rootQ, fullfile(rootQ, '5_Validation'));
try
    T = Test_FloquetTab_v2(struct('SnapshotFolder', fullfile(rootQ, '_scratch_poincare_checks', 'p5_snapshots')));
    writetable(T, fullfile(rootQ, '_scratch_poincare_checks', 'floquet_tab_test.csv'));
catch ME
    disp(getReport(ME, 'extended', 'hyperlinks', 'off'));
end
path(p0);
