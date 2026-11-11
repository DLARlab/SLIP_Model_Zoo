classdef InjectedProgressJacobian_v3 < handle
    % Test fixture: fail a real derivative probe after fsolve makes progress.
    properties
        Calls = 0
    end
    methods
        function [J,f,info]=compute(obj,callback,u)
            obj.Calls=obj.Calls+1;
            if obj.Calls==3
                callback(u+42); % The residual owns the injected failure.
            end
            fd=FiniteDifferenceJacobian_v3('Method','central','RelativeStep',1e-6);
            [J,f,info]=fd.compute(callback,u);
        end
    end
end
