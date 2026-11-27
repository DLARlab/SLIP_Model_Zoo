classdef SectionVelocityConstrainedEnergyResidual_v3 < handle
    %SECTIONVELOCITYCONSTRAINEDENERGYRESIDUAL_V3 Free energy, external section vx.
    % w=[independent u;E], p=[unchanged physical10;section_vx_target].
    % Canonical flight-apex correspondence remains a separate admission check.
    properties (SetAccess=private)
        Family
        Map
        PhysicalParameter
        ClosureTolerance
        SectionPosition
        ResidualScale
    end
    methods
        function obj=SectionVelocityConstrainedEnergyResidual_v3(family,scale)
            assert(isa(family,'EnergyFamilyResidual_v3')&&isscalar(family), ...
                'SectionVelocityFamily:Family','Use the existing physical energy-family chart.');
            at=find(family.CoordinateIndices==2);
            assert(isscalar(at),'SectionVelocityFamily:SectionCoordinate', ...
                'The declared chart must own native horizontal section velocity exactly once.');
            n=numel(family.CoordinateIndices)+1;
            if nargin<2||isempty(scale),scale=ones(n,1);end
            assert(isa(scale,'double')&&isreal(scale)&&isvector(scale)&&numel(scale)==n&&all(isfinite(scale(:)))&&all(scale(:)>0), ...
                'SectionVelocityFamily:Scale','Use one finite positive equation scale per free-energy unknown.');
            obj.Family=family;obj.Map=family.Map;obj.PhysicalParameter=family.PhysicalParameter;
            obj.ClosureTolerance=family.ClosureTolerance;obj.SectionPosition=at;obj.ResidualScale=scale(:);
        end
        function [u,E,physical,target]=unpack(obj,w,p)
            obj.checkCoordinates(w);p=p(:);
            assert(isa(p,'double')&&isreal(p)&&numel(p)==11&&all(isfinite(p))&& ...
                isequal(p(1:10),obj.PhysicalParameter), ...
                'SectionVelocityFamily:Parameter','Keep physical10 fixed; p11 is section velocity, not energy.');
            u=w(1:end-1);u=u(:);E=w(end);physical=p(1:10);target=p(11);
        end
        function x=fullState(obj,w,varargin)
            obj.checkCoordinates(w);
            if ~isempty(varargin),obj.unpack(w,varargin{1});end
            if numel(varargin)>=2,obj.checkMode(varargin{2});end
            x=obj.Family.fullState(w(1:end-1));
        end
        function value=linearSelector(obj,w,p)
            [u,~,~,target]=obj.unpack(w,p);value=u(obj.SectionPosition)-target;
        end
        function metadata=coordinateMetadata(obj,w,p)
            [u,E,~,target]=obj.unpack(w,p);
            metadata=struct('schema','section-velocity-free-energy-coordinate-declaration-v1', ...
                'physical_state_coordinate_count',numel(u),'unknown_count',numel(w), ...
                'energy_coordinate_index',numel(w),'requested_energy',E,'energy_is_free',true, ...
                'energy_parameter_index',[],'family_parameter_name','section_velocity', ...
                'family_parameter_value',target,'family_parameter_index',11,'family_parameter_is_physical',false, ...
                'actual_section_velocity',u(obj.SectionPosition),'section_velocity_residual',u(obj.SectionPosition)-target, ...
                'scope','Coordinate declaration only; no map, flight-apex or physical qualification is performed.');
        end
        function r=evaluate(obj,w,p,q)
            [r,~]=obj.evaluateWithInfo(w,p,q);
        end
        function [r,info]=evaluateWithInfo(obj,w,p,q,context)
            if nargin<5,context=struct();end
            [u,E,physical,target]=obj.unpack(w,p);obj.checkMode(q);
            [base,info]=obj.Family.evaluateWithInfo(u,[physical;E],q,context);
            selector=u(obj.SectionPosition)-target;rows=[base(:);selector];
            assert(numel(rows)==numel(w),'SectionVelocityFamily:Square','Family plus selector must remain square.');
            r=rows./obj.ResidualScale;
            info.physical_residual=rows;info.scaled_residual=r;info.residual_scale=obj.ResidualScale;
            info.requested_energy=E;info.augmented_energy=E;
            info.energy_is_free=true;info.energy_parameter_index=[];
            info.constraint_residual=selector;info.section_velocity_residual=selector;
            info.family_parameter_name='section_velocity';info.family_parameter_value=target;
            info.family_parameter_index=11;info.family_parameter_is_physical=false;
            info.actual_section_velocity=u(obj.SectionPosition);
            info.observable_definition='native full state14(2) at the declared section';
            info.section_velocity_coordinate_metadata=obj.coordinateMetadata(w,p);
        end
        function orbit=createOrbit(obj,w,p,q,info)
            % Natural makePoint may request a diagnostic orbit after refusal.
            % Missing native evidence never triggers an additional map call.
            orbit=[];
            if nargin<5||~isstruct(info)||~isscalar(info)|| ...
                    ~isfield(info,'full_physical_closure_norm'),return;end
            [u,E,physical,~]=obj.unpack(w,p);obj.checkMode(q);
            orbit=obj.Family.createOrbit(u,[physical;E],q,info);
        end
        function [modes,details]=modeCandidates(obj,w,p,q)
            [u,E,physical,~]=obj.unpack(w,p);obj.checkMode(q);
            [modes,details]=obj.Family.modeCandidates(u,[physical;E],q);
        end
    end
    methods (Access=private)
        function checkCoordinates(obj,w)
            assert(isa(w,'double')&&isreal(w)&&isvector(w)&&numel(w)==numel(obj.Family.CoordinateIndices)+1&&all(isfinite(w(:))), ...
                'SectionVelocityFamily:Coordinates','Use finite [independent physical coordinates;owned energy] unknowns.');
        end
        function checkMode(obj,q)
            assert((islogical(q)||isnumeric(q))&&isvector(q)&&numel(q)==4&& ...
                all(isfinite(q(:)))&&all(q(:)==0|q(:)==1)&&isequal(logical(q(:)),logical(obj.Family.Chart.mode(:))), ...
                'SectionVelocityFamily:Mode','A mode change needs an explicitly registered new chart.');
        end
    end
end
