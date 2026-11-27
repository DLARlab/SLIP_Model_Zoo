classdef EnergyJournalResidualFixture_v3
    %ENERGYJOURNALRESIDUALFIXTURE_V3 Algebraic metadata transport only.
    % No physical map, trajectory or orbit admission is manufactured.
    properties
        Map = []
        Declaration
    end
    methods
        function obj=EnergyJournalResidualFixture_v3(declaration)
            obj.Declaration=declaration;
        end
        function [r,info]=evaluateWithInfo(obj,u,p,~,varargin)
            r=u(1)-2;info=obj.Declaration;
            info.valid=true;info.physical_residual=r;
            if isfield(info,'energy_parameter_index')&&isnumeric(info.energy_parameter_index)&& ...
                    isscalar(info.energy_parameter_index)&&isfinite(info.energy_parameter_index)&& ...
                    info.energy_parameter_index>=1&&info.energy_parameter_index<=numel(p)
                info.augmented_energy=p(info.energy_parameter_index);
            elseif isfield(info,'energy_is_free')&&isequal(info.energy_is_free,true)
                info.augmented_energy=u(end);
            end
        end
        function x=fullState(~,u,varargin),x=u(:);end
        function orbit=createOrbit(varargin) %#ok<STOUT>
            error('EnergyJournalResidualFixture_v3:NoOrbit','An algebraic metadata fixture cannot create a physical orbit.');
        end
    end
end
