function apexcut()
% For sampled columns of stored branches: every apex of the stride, whether
% it lies in flight, its pitch rate, and the label the orbit gets when cut there.
G = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/';
files = {'10_20_0p85_ll0p7/C1/C1_BG2_10_20_0p85_ll0p7.mat', '10_20_0p85_ll0p7/C1/C1_BE1_10_20_0p85_ll0p7.mat', ...
         '10_20_0p85_ll0p7/C2/C2_BG2_10_20_0p85_ll0p7.mat', '10_20_0p85_ll0p7/C2/C2_HG2_10_20_0p85_ll0p7.mat', ...
         '10_20_0p85_ll0p7/C2/C2_FG2_H_10_20_0p85_ll0p7.mat', '10_20_0p85_ll0p7/C2/C2_GG2_10_20_0p85_ll0p7.mat', ...
         '10_20_0p85_ll0p7/C2/C2_GE2_10_20_0p85_ll0p7.mat', 'C1/C1_BE2_10_20_2.mat', 'C2/C2_BG2_10_20_2.mat'};
for f = 1:numel(files)
    r = load([G files{f}]); R = r.results; n = size(R,2);
    fprintf('\n%s (%d columns)\n', files{f}, n);
    for k = round(linspace(1, n, 5))
        [~, a0, ~, ~, inf0] = Gait_Identification(R(:,k));
        apex = ApexStructure(R(1:22,k), R(23:29,k));
        s = sprintf('  col %4d v %6.3f stored %-6s |', k, inf0.meanSpeed, a0);
        for q = 1:numel(apex)
            [~, aq] = Gait_Identification([apex(q).Z; R(23:29,k)]);
            s = [s sprintf(' %s%s dphi %+.2f %s |', ifelse(apex(q).n_stance==0,'flight','stance'), ...
                 ifelse(apex(q).is_start,'*',''), apex(q).dphi, aq)]; %#ok<AGROW>
        end
        disp(s);
    end
end
end
function o = ifelse(c, a, b)
if c, o = a; else, o = b; end
end
