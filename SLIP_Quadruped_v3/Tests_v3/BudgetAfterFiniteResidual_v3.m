classdef BudgetAfterFiniteResidual_v3 < handle
    %BUDGETAFTERFINITERESIDUAL_V3 Test-only refusal after a finite evaluation.
    % No trajectory or accepted physical orbit is manufactured by this fixture.
    properties
        Map
        State
        Evaluations=0
    end
    methods
        function obj=BudgetAfterFiniteResidual_v3(map,state)
            obj.Map=map;obj.State=state;
        end
        function [r,info]=evaluateWithInfo(obj,~,~,~,varargin)
            obj.Evaluations=obj.Evaluations+1;
            if obj.Evaluations>1
                error('RootSolver_v3:MapEvaluationBudget','Injected budget refusal after one finite service evaluation.');
            end
            r=1;info=struct('success',true,'valid',true,'physical_residual',1);
        end
        function x=fullState(obj,varargin),x=obj.State;end
        function [modes,details]=modeCandidates(~,~,~,q)
            modes={q};details=struct([]);
        end
        function orbit=createOrbit(varargin) %#ok<STOUT>
            error('BudgetAfterFiniteResidual_v3:NoOrbit','A refusing test fixture cannot create an orbit.');
        end
    end
end
