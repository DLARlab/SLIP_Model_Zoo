function ParameterVarying2D_Quadruped_v2(para_new,ParaScan,radius,numOPTS,runOptions)
%PARAMETERVARYING2D_QUADRUPED_V2 Move every branch of the current folder to a new parameter value.
%   ParameterVarying2D_Quadruped_v2(PARA_NEW, PARASCAN, RADIUS, NUMOPTS) runs
%   without the GUI on every .mat file of the current folder (each must hold
%   a branch RESULTS, 29xN): it takes the two neighbouring solutions at 30 %
%   of the branch, moves them in ten equal steps from the branch's value
%   of parameter PARASCAN ('kl', 'ks', 'j', 'll', 'lb' or 'krl') to
%   PARA_NEW (fsolve with NUMOPTS at each step), separates them to at
%   least RADIUS, continues the branch there
%   (NumericalContinuation1D_Quadruped_v2 with RADIUS, NUMOPTS) and saves
%   it in the current folder. The file keeps the name of the branch it
%   started from, with its continuum prefix when that has one, at the new
%   parameters (BranchFileName, BranchNameParts):
%       C2_HG2_H_10_20_2.mat, PARASCAN 'j', PARA_NEW 2.5 -> C2_HG2_H_10_20_2p5.mat
%   a file not named by the convention gives a name from the gait label of
%   the new branch. The GUI's Continuation tab (Para, 2D) does the same
%   for one branch with seed and radius control;
%   NumericalContinuation2D_Quadruped_v2 scans several values.
%
%   ParameterVarying2D_Quadruped_v2(..., RUNOPTIONS) passes RUNOPTIONS to
%   NumericalContinuation1D_Quadruped_v2, e.g. the contact rules
%   struct('AdmissibilityPreset', 'search') or AllowTension,
%   AllowNegativeSpeed, RequireRetraction (ContinuationAdmissibilitySettings).
%
%   Example (in a folder of branch files):
%       numOPTS = optimset('Algorithm', 'levenberg-marquardt', 'Display', 'off', ...
%           'TolFun', 1e-12, 'TolX', 1e-12);
%       ParameterVarying2D_Quadruped_v2(2.5, 'j', 0.05, numOPTS)

if nargin < 5 || isempty(runOptions), runOptions = struct(); end

switch ParaScan
    case 'kl'
        pindex = 1;
    case 'ks'
        pindex = 2;
    case 'j'
        pindex = 3;
    case 'll'
        pindex = 4;
    case 'lb'
        pindex = 6;
    case 'krl'
        pindex = 7;
end


fileinfo = dir('*.mat');

fnames = {fileinfo.name};

for i = 1:size(fnames,2)
    filename = cell2mat(fnames(i));
    load(filename)
    
    if round(0.3*size(results,2)) == 0
        xINIIAL1 = results(1:22,ceil(0.3*size(results,2)));
        xINIIAL2 = results(1:22,ceil(0.3*size(results,2))+1);
    else
        xINIIAL1 = results(1:22,round(0.3*size(results,2)));    
        xINIIAL2 = results(1:22,round(0.3*size(results,2))+1);
    end
    Para     = results(23:end,1);

    para_last = Para(pindex);

    [xFINAL1, xFINAL2, Para] = InterimSearch( para_new, para_last, pindex, xINIIAL1, xINIIAL2, Para, numOPTS);
    disp('Norm = ')
    norm(xFINAL1-xFINAL2)
    while norm(xFINAL1-xFINAL2)<radius
        disp('Distance between initials too short.')
        xINIIAL2 = xFINAL2 + (rand-0.0)*0.01;
        [xFINAL2, ~] = fsolve(@(X) Quadrupedal_ZeroFun_v2(X,Para,'skipSolve'), xINIIAL2, numOPTS);
        disp('Norm = ')
        norm(xFINAL1-xFINAL2)
    end

    disp('Numertical search starts')
    pause(1)
 
    disp('Numertical search starts')
    pause(1)
    results = NumericalContinuation1D_Quadruped_v2(xFINAL1,xFINAL2,Para,radius,numOPTS,runOptions);

    SaveSolutionBranch(results,filename)

    pause(1)
    disp('Solution saved:')
    disp(filename)
    if isfile('solution_staging.mat'), delete('solution_staging.mat'); end

    
end

end

%% Interim Search: Given two parameters, change gradually by 10 steps from para_last to para_current
function [xFINAL1, xFINAL2, Para] = InterimSearch(para_current,para_last,pindex, xINIIAL1, xINIIAL2, Para, numOPTS)
    disp('Initial parameter: ' +  string(para_last))
    disp('Target parameter: '  +  string(para_current))
    pause(0.5)
    inter = ( para_current - para_last )/10 ;
    for m = 1:10
        Para(pindex) = para_last + m*inter;
        [xFINAL1, ~] = fsolve(@(X) Quadrupedal_ZeroFun_v2(X,Para,'skipSolve'), xINIIAL1, numOPTS);
        [xFINAL2, ~] = fsolve(@(X) Quadrupedal_ZeroFun_v2(X,Para,'skipSolve'), xINIIAL2, numOPTS);
        xINIIAL1 = xFINAL1;
        xINIIAL2 = xFINAL2;
        disp('Para = ')
        disp(Para)
        pause(0.5)
        [gait,abbr, color_plot, linetype] = Gait_Identification(xFINAL1);
        disp('Current Gait: ')
        disp(abbr)
    end

end
%% Save Solution Branch: named like the branch it started from, at the new parameters
function SaveSolutionBranch(result,sourceFile)
    results = result;
    % [C<k>_]<family>_<kl>_<ks>_<J>[_<key><value>].mat (BranchFileName),
    % as the Continuation tab names a parameter-varying run; a source not
    % named by the convention gives the gait label of the new branch.
    parts = BranchNameParts(sourceFile);
    family = '';
    if parts.valid
        family = [parts.prefix parts.family];
    end
    filename = BranchFileName(results, family, pwd);
    save(filename,'results')
    
end