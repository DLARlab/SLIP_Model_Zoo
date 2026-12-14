function regimes()
% Regime used for the canonical apex (BD2: hind and fore mid-stances 0.3-0.7 of a stride apart).
G = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/10_20_0p85_ll0p7/';
files = {'C1/C1_BG2','C1/C1_BE1','C1/C1_GG1','C1/C1_GE1','C1/C1_HE1','C2/C2_BG2','C2/C2_GG2','C2/C2_GG2_H','C2/C2_GE2','C2/C2_FG2_L'};
for f = 1:numel(files)
    r = load([G files{f} '_10_20_0p85_ll0p7.mat']); R = r.results; n = size(R,2);
    reg = strings(1,0); v = [];
    for k = round(linspace(1, n, 9))
        [~, info] = PoincareSectionRegulation(R(:,k), struct('Polish', false));
        reg(end+1) = string(info.regime); %#ok<AGROW>
        [~,~,~,~,gi] = Gait_Identification(R(:,k)); v(end+1) = gi.meanSpeed; %#ok<AGROW>
    end
    fprintf('%-12s %s | speeds %s\n', files{f}, strjoin(reg, ' '), mat2str(round(v,2)));
end
end
