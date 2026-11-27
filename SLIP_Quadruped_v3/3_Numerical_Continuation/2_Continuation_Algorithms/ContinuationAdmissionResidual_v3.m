classdef ContinuationAdmissionResidual_v3 < handle
    %CONTINUATIONADMISSIONRESIDUAL_V3 Lift a physical residual for shared admission.
    % The optional final unknown is one declared parameter; the selector is
    % inside the square system. Locality bounds reject remote Newton trials.
    properties (SetAccess=private)
        Base
        Map
        ReferenceParameter
        ActiveParameterIndex
        Constraint
        Locality
        Augmented
    end
    methods
        function obj=ContinuationAdmissionResidual_v3(base,p,index,constraint,locality)
            if nargin<5,locality=struct();end
            if ~(isobject(base)&&isprop(base,'Map')&&ismethod(base,'fullState') ...
                    &&ismethod(base,'createOrbit')&&ismethod(base,'evaluateWithInfo'))
                error('ContinuationAdmissionResidual_v3:PhysicalContract', ...
                    'Physical continuation requires Map, fullState, evaluateWithInfo and createOrbit; select algebraic mode explicitly for a generic callback.');
            end
            obj.Base=base;obj.Map=base.Map;obj.ReferenceParameter=p(:);
            obj.ActiveParameterIndex=index;obj.Constraint=constraint;
            obj.Locality=locality;obj.Augmented=~isempty(constraint);
        end
        function [u,p]=unpack(obj,w)
            p=obj.ReferenceParameter;u=w(:);
            if obj.Augmented,p(obj.ActiveParameterIndex)=w(end);u=w(1:end-1);end
        end
        function x=fullState(obj,w,varargin)
            [u,p]=obj.unpack(w);
            q=[];if numel(varargin)>=2,q=varargin{2};end
            try,x=obj.Base.fullState(u,p,q);catch exception
                if ~any(strcmp(exception.identifier,{'MATLAB:TooManyInputs','MATLAB:maxrhs'})),rethrow(exception);end
                try,x=obj.Base.fullState(u,p);catch second
                    if ~any(strcmp(second.identifier,{'MATLAB:TooManyInputs','MATLAB:maxrhs'})),rethrow(second);end
                    x=obj.Base.fullState(u);
                end
            end
        end
        function r=evaluate(obj,w,p,q)
            [r,~]=obj.evaluateWithInfo(w,p,q);
        end
        function [r,info]=evaluateWithInfo(obj,w,~,q,context)
            if nargin<5,context=struct();end
            obj.checkLocality(w);
            [u,p]=obj.unpack(w);[r,info]=obj.Base.evaluateWithInfo(u,p,q,context);
            physical=r(:);
            if isfield(info,'physical_residual'),physical=info.physical_residual(:);end
            selector=0;
            if isfield(info,'constraint_residual'),selector=info.constraint_residual;end
            if obj.Augmented
                selector=obj.Constraint.normal(:).'*(w(:)-obj.Constraint.reference(:))-obj.Constraint.target;
                r=[r(:);selector];physical=[physical;selector];
            end
            info.physical_residual=physical;info.constraint_residual=selector;
            if isa(obj.Base,'EnergyFamilyResidual_v3'),info.requested_energy=p(11);end
            % A nested residual declares whether its own unknowns include E.
            % A parameter index describes this Base call only, not p(11)
            % by convention: index11 can instead be an observable such as
            % clearance. Never replace an already-owned inner E by it.
            energyFree=[];energyIndex=[];
            if isfield(info,'energy_is_free'),energyFree=info.energy_is_free;end
            if isfield(info,'energy_parameter_index'),energyIndex=info.energy_parameter_index;end
            if isempty(energyFree)&&(isnumeric(energyFree)||islogical(energyFree))&&isreal(energyFree)&&~issparse(energyFree)
                energyFree=[];
            else
                assert(islogical(energyFree)&&isscalar(energyFree), ...
                    'ContinuationAdmissionResidual_v3:EnergyMetadata','energy_is_free must be scalar logical or empty unknown.');
            end
            if isempty(energyIndex)&&(isnumeric(energyIndex)||islogical(energyIndex))&&isreal(energyIndex)&&~issparse(energyIndex)
                energyIndex=[];
            else
                assert(isnumeric(energyIndex)&&isreal(energyIndex)&&isscalar(energyIndex)&&~issparse(energyIndex)&& ...
                    isfinite(energyIndex)&&energyIndex>=1&&energyIndex==fix(energyIndex)&&energyIndex<=numel(p), ...
                    'ContinuationAdmissionResidual_v3:EnergyMetadata','An energy parameter index must name one supplied parameter.');
            end
            if obj.Augmented&&isequal(energyFree,false)&&~isempty(energyIndex)&&energyIndex==obj.ActiveParameterIndex
                energyFree=true;info.augmented_energy=p(obj.ActiveParameterIndex);
            end
            info.energy_is_free=energyFree;
            % This wrapper captures ReferenceParameter and ignores its
            % caller's p. No external parameter now owns the nested energy.
            info.energy_parameter_index=[];
        end
        function orbit=createOrbit(obj,w,~,q,info)
            [u,p]=obj.unpack(w);
            if nargin<5,[~,info]=obj.evaluateWithInfo(w,p,q);end
            orbit=obj.Base.createOrbit(u,p,q,info);
        end
        function [modes,details]=modeCandidates(obj,w,~,q)
            [u,p]=obj.unpack(w);
            if ismethod(obj.Base,'modeCandidates')
                [modes,details]=obj.Base.modeCandidates(u,p,q);
            else,modes={q};details=struct([]);end
        end
    end
    methods (Access=private)
        function checkLocality(obj,w)
            if isempty(fieldnames(obj.Locality)),return;end
            limits=obj.Locality;
            predictorDistance=norm((w(:)-limits.predictor(:))./limits.scale(:));
            baseDistance=norm((w(:)-limits.base(:))./limits.scale(:));
            if predictorDistance>limits.predictor_radius || baseDistance>limits.base_radius
                error('ContinuationAdmissionResidual_v3:Locality', ...
                    'Trial leaves registered corrector neighborhood (predictor %.6g, base %.6g).',predictorDistance,baseDistance);
            end
        end
    end
end
