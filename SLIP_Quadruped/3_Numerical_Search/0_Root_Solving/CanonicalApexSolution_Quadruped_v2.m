function [xCanonical, sectionInfo, sectionText] = CanonicalApexSolution_Quadruped_v2(xSolved, paraSolved)
%CANONICALAPEXSOLUTION_QUADRUPED_V2 A solved orbit written at its canonical apex.
%   [XCANONICAL, SECTIONINFO, SECTIONTEXT] = CanonicalApexSolution_Quadruped_v2(X, PARA)
%   applies PoincareSectionRegulation to the solution X (22x1) with PARA, so
%   that one orbit has one stored representative (BUILD_PLAN 1.3): BD2 gaits
%   at the apex of largest pitch rate, all others at the highest apex.
%   XCANONICAL is the moved solution when SECTIONINFO.status is 'shifted',
%   else X. SECTIONTEXT describes the outcome in one line (shown in the GUI's
%   Solved Solution Info). If the regulation throws, X is returned with an
%   empty SECTIONINFO and SECTIONTEXT 'not checked (<message>)'.

    xCanonical = xSolved(:);
    sectionInfo = struct();
    try
        [canonicalResults, sectionInfo] = PoincareSectionRegulation([xSolved(:); paraSolved(:)]);
    catch ME
        sectionText = ['not checked (' ME.message ')'];
        return;
    end
    apexRule = 'highest apex';
    if strcmp(sectionInfo.regime, 'BD2')
        apexRule = 'apex of largest pitch rate';
    end
    switch sectionInfo.status
        case 'canonical'
            sectionText = sprintf('canonical (%s)', apexRule);
        case 'shifted'
            xCanonical = canonicalResults(1:22);
            sectionText = sprintf('moved %.3f of a stride to the canonical apex (%s)', ...
                sectionInfo.theta / xSolved(22), apexRule);
        otherwise
            sectionText = sprintf('kept as solved (%s)', sectionInfo.status);
    end
    if ~sectionInfo.regular
        sectionText = [sectionText ', irregular apex'];
    end
end
