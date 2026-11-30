rootQ = '/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped';
p0 = path; addpath(rootQ);
try
    out = fullfile(rootQ, '_scratch_poincare_checks', 'p5_snapshots');
    if ~isfolder(out), mkdir(out); end
    [fig, api] = SLIP_Quadruped_GUI('Visible', 'off');
    api.LoadDataset(fullfile(rootQ, 'P2_All_Common_Quadrupedal_Gaits', '0_Road_Map_v2_Canonical'), 'BD1_10_20_2_BE.mat');
    api.SelectIndex(120);
    t = findobj(fig, 'Type', 'uitab', 'Title', 'Floquet'); t.Parent.SelectedTab = t;
    drawnow; exportapp(fig, fullfile(out, 'layout_floquet.png'));
    t = findobj(fig, 'Type', 'uitab', 'Title', 'Oscillator Plot'); t.Parent.SelectedTab = t;
    drawnow; exportapp(fig, fullfile(out, 'layout_oscillator.png'));
    old = dir(fullfile(tempdir, 'floquet_tab_test_*'));
    api.LoadDataset(fullfile(old(1).folder, old(1).name, 'Branches'), 'BE_slice_ray1.mat');
    t = findobj(fig, 'Type', 'uitab', 'Title', 'Floquet'); t.Parent.SelectedTab = t;
    drawnow; exportapp(fig, fullfile(out, 'layout_floquet_not_analysed.png'));
    close(fig); disp('shots OK');
catch ME
    disp(getReport(ME, 'extended', 'hyperlinks', 'off'));
end
path(p0);
