%% This version of the dynamic model is designed for tunable system parameters: Para = [k,ks,J,lb,l]
%  The code is using ode function to integrate the system dynamics.
%  The script cnsists of:  1. Defining initial states, parameters, and phase
%                          2. Integrate the system using different ODE function base the phase (timing variables)
%                          3. The ODE functions: Stance Dynamics and Swing Dynamics
%                          4. Functions that compute the stance leg accelerations
%                          5. Computing the ground reaction forces
%  In this version v2, the stance dynamics are calculated based on input lb.

%  The output of the script consists of: 1. Residual values defined by periodic and holonomic constraints
%                                        2. States, Time, Parameters of the system
%                                        3. Vertical Ground Reaction Force
%                                        4. The States at Touchdown and Liftoff Timings

%% Dynamics Start from here: 
function [residual, T, Y, P, GRFs, Y_EVENT] = Quadrupedal_ZeroFun_v2(varargin)
    
    stiff_ode = 0;

    % if nargin < 3
    %     constraints = {}; % Set constraints to an empty string if not provided
    % end
    

    %— detect skip‐solve flag and strip it out —
    skipSolve = false;
    if ~isempty(varargin) && ischar(varargin{end}) ...
            && strcmp(varargin{end},'skipSolve')
        skipSolve = true;
        varargin(end) = [];
    end

    %— now parse your three numeric inputs + optional constraints —
    [X, E, Para, constraints] = ParseTransitionInputs(varargin{:});

    % abort if parse failed
    if isempty(X)
        return;
    end

    %— only enforce the foot‐on‐ground timing at the top level —
    if ~skipSolve
        E = EnforceEventTimingQuad( X, E, Para,constraints );
    end

    %**********************************************************************
    % General Preparation
    %**********************************************************************

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % Initial states
    x0        = 0;
    dx0       = X(1); 
    y0        = X(2);
    dy0       = X(3);
    phi0      = X(4);
    dphi0     = X(5);    
    alphaBL0  = X(6);   % Left legs
    dalphaBL0 = X(7);
    alphaFL0  = X(8);
    dalphaFL0 = X(9);
    
    alphaBR0  = X(10);  % Right legs
    dalphaBR0 = X(11);
    alphaFR0  = X(12);
    dalphaFR0 = X(13); 
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % Event timing:
    E = EventTimingRegulation(E); % Move all timing values into [0..tAPEX]

    tBL_TD    = E(1);
    tBL_LO    = E(2);
    tFL_TD    = E(3);
    tFL_LO    = E(4);
    
    tBR_TD    = E(5);
    tBR_LO    = E(6);
    tFR_TD    = E(7);
    tFR_LO    = E(8);
    
    tAPEX     = E(9);
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % System Parameters

    M  = 1;       % Set the torso mass to be 1
    
    % Identical Parameters
    k   = Para(1); % linear leg stiffness of legs
    ks  = Para(2); % swing stiffness of legs, omega = sqrt(ks);
    J   = Para(3); % torso pitching inertia
    l   = Para(4); % Ratio between resting leg length and main body l/L, usually set to be 1.
    osa = Para(5); % Resting angle of swing leg motion 
    
    % Asymmetrical Parameters

    lb = Para(6); % distance from COM to hip joint/length of torso
    % lf = 1-lb;  % distance from COM to shoulder joint/length of torso

    
    kr = Para(7); % ratio of linear stiffness between back and front legs: kr = kb/kf, when kb+kf = 2*k;
    kb = 2*k/(1+ 1/kr);
    kf = 2*k/(1+ kr);
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


    %**********************************************************************
    % Integration
    %**********************************************************************
    % Set up start of integration:
    T_START = 0;
    Y_START = [x0, dx0, y0, dy0, phi0, dphi0,...
               alphaBL0, dalphaBL0, alphaFL0, dalphaFL0,...
               alphaBR0, dalphaBR0, alphaFR0, dalphaFR0];
    % Integrate motion in 4 steps, which are determined by the order of the
    % event times: 
    % Determine this order (iEVENT(i) is the Eventnumber of the ith event)
    [tEVENT,iEVENT] = sort([tBL_TD,tBL_LO,tFL_TD,tFL_LO,tBR_TD,tBR_LO,tFR_TD,tFR_LO,tAPEX]);
    % Prepare output:
    T = [];
    Y = [];
    Y_EVENT = zeros(9,14);

    for i = 1:9 %Integrate motion i/5
        % Figure out the current contact configuration (this is used in the
        % dynamics function)
        t_ = (T_START+tEVENT(i))/2;
        
        if ((t_>tBL_TD && t_<tBL_LO && tBL_TD<tBL_LO) || ((t_<tBL_LO || t_>tBL_TD) && tBL_TD>tBL_LO))
            contactBL = true;
        else
            contactBL = false;
        end
        if ((t_>tFL_TD && t_<tFL_LO && tFL_TD<tFL_LO) || ((t_<tFL_LO || t_>tFL_TD) && tFL_TD>tFL_LO))
            contactFL = true;
        else
            contactFL = false;
        end
        
        
        if ((t_>tBR_TD && t_<tBR_LO && tBR_TD<tBR_LO) || ((t_<tBR_LO || t_>tBR_TD) && tBR_TD>tBR_LO))
            contactBR = true;
        else
            contactBR = false;
        end
        if ((t_>tFR_TD && t_<tFR_LO && tFR_TD<tFR_LO) || ((t_<tFR_LO || t_>tFR_TD) && tFR_TD>tFR_LO))
            contactFR = true;
        else
            contactFR = false;
        end
        
        % Set up solver     
        %************************
        % Variable time step solver:
        % Setup ode solver options: 
            
%         options = odeset('RelTol',1e-12,'AbsTol',1e-12);
        
            if  abs(T_START - tEVENT(i))<1e-12 % T_START == tEVENT(i)  
                % make sure the time interval is valid
                Y_PART = Y_START;
                T_PART = T_START;
            else

                if X(1) < 15
                    options = odeset('RelTol',1e-12,'AbsTol',1e-12);
                else
                    options = odeset('RelTol',1e-13,'AbsTol',1e-13);
                end

                if stiff_ode == 1
                    [T_PART,Y_PART] = ode15s(@ode,[T_START,tEVENT(i)],Y_START,options);
                else
                    [T_PART,Y_PART] = ode45(@ode,[T_START,tEVENT(i)],Y_START,options);
                end
                
            end   
        
        % Event handlers:
        if iEVENT(i)==1
            % If this is EVENT 1, append hind leg touchdown L:
            T_PART=[T_PART;T_PART(end)]; 
            Y_PART=[Y_PART;Y_PART(end,:)];
            Pv1 = [Y_PART(end,[1 3 5 7 9]), Y_PART(end,[1 3 5 7 9]+1), zeros(1,5), lb]';
            Y_PART(end,8) = Func_alphaB_VA_v2(Pv1);
        end
        
        if iEVENT(i)==3
            % If this is EVENT 3, append front leg touchdown R:
            T_PART=[T_PART;T_PART(end)];
            Y_PART=[Y_PART;Y_PART(end,:)];
            Pv2 = [Y_PART(end,[1 3 5 7 9]), Y_PART(end,[1 3 5 7 9]+1), zeros(1,5), lb]';
            Y_PART(end,10) = Func_alphaF_VA_v2(Pv2);
        end
        
        if iEVENT(i)==5
            % If this is EVENT 5, append hind leg touchdown L:
            T_PART=[T_PART;T_PART(end)]; 
            Y_PART=[Y_PART;Y_PART(end,:)];
            Pv3 = [Y_PART(end,[1 3 5 11 13]), Y_PART(end,[1 3 5 11 13]+1), zeros(1,5), lb]';
            Y_PART(end,12) = Func_alphaB_VA_v2(Pv3);
        end
        
        if iEVENT(i)==7
            % If this is EVENT 3, append front leg touchdown R:
            T_PART=[T_PART;T_PART(end)];
            Y_PART=[Y_PART;Y_PART(end,:)];
            Pv4 = [Y_PART(end,[1 3 5 11 13]), Y_PART(end,[1 3 5 11 13]+1), zeros(1,5), lb]';
            Y_PART(end,14) = Func_alphaF_VA_v2(Pv4);
        end
        
        
        if iEVENT(i)==2
            % If this is EVENT 1, append hind leg touchdown L:
            T_PART=[T_PART;T_PART(end)]; 
            Y_PART=[Y_PART;Y_PART(end,:)];
            Pv1 = [Y_PART(end,[1 3 5 7 9]), Y_PART(end,[1 3 5 7 9]+1), zeros(1,5), lb]';
            Y_PART(end,8) = Func_alphaB_VA_v2(Pv1);
        end
        
        if iEVENT(i)==4
            % If this is EVENT 3, append front leg touchdown R:
            T_PART=[T_PART;T_PART(end)];
            Y_PART=[Y_PART;Y_PART(end,:)];
            Pv2 = [Y_PART(end,[1 3 5 7 9]), Y_PART(end,[1 3 5 7 9]+1), zeros(1,5), lb]';
            Y_PART(end,10) = Func_alphaF_VA_v2(Pv2);
        end
        
        if iEVENT(i)==6
            % If this is EVENT 5, append hind leg touchdown L:
            T_PART=[T_PART;T_PART(end)]; 
            Y_PART=[Y_PART;Y_PART(end,:)];
            Pv3 = [Y_PART(end,[1 3 5 11 13]), Y_PART(end,[1 3 5 11 13]+1), zeros(1,5), lb]';
            Y_PART(end,12) = Func_alphaB_VA_v2(Pv3);
        end
        
        if iEVENT(i)==8
            % If this is EVENT 3, append front leg touchdown R:
            T_PART=[T_PART;T_PART(end)];
            Y_PART=[Y_PART;Y_PART(end,:)];
            Pv4 = [Y_PART(end,[1 3 5 11 13]), Y_PART(end,[1 3 5 11 13]+1), zeros(1,5), lb]';
            Y_PART(end,14) = Func_alphaF_VA_v2(Pv4);
        end
        
    
        % Compose total solution
        T = [T;T_PART];
        Y = [Y;Y_PART];

        % Extract values at Events
        Y_EVENT(iEVENT(i),:)=Y(end,:);
        % Prepare initial values for next integration:
        T_START = T(end);
        Y_START = Y(end,:);
    end

    P = [tBL_TD,tBL_LO,tFL_TD,tFL_LO,tBR_TD,tBR_LO,tFR_TD,tFR_LO,tAPEX,k,ks,J,l,osa,lb,kr];
    
    [GRF,GRF_X,GRF_Y] = ComputeGRF(P,Y,T);
    GRFs = [GRF GRF_X GRF_Y];
     
    %**********************************************************************
    % Compute Residuals: Physical Constraints and Poincare Section
    %**********************************************************************
    
    residual = zeros(8,1);
    
    % Relbbel event values:
    YBL_TD = Y_EVENT(1,:)';
    YBL_LO = Y_EVENT(2,:)';
    YFL_TD = Y_EVENT(3,:)';
    YFL_LO = Y_EVENT(4,:)';

    YBR_TD = Y_EVENT(5,:)';
    YBR_LO = Y_EVENT(6,:)';
    YFR_TD = Y_EVENT(7,:)';
    YFR_LO = Y_EVENT(8,:)';    
    
    YAPEX  = Y_EVENT(9,:)';

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % Physical Constraints
       
    % At the touch-down events, the feet have to be on the ground:
    residual(1)  = YBL_TD(3)  - lb*sin(YBL_TD(5)) - l*cos(YBL_TD(5)+YBL_TD(7));
    residual(2)  = YFL_TD(3)  + (1-lb)*sin(YFL_TD(5)) - l*cos(YFL_TD(5)+YFL_TD(9));
    % At the lift-off events, the feet also have to be on the ground:
    residual(3)  = YBL_LO(3)  - lb*sin(YBL_LO(5)) - l*cos(YBL_LO(5)+YBL_LO(7));
    residual(4)  = YFL_LO(3)  + (1-lb)*sin(YFL_LO(5)) - l*cos(YFL_LO(5)+YFL_LO(9));
    
    % At the touch-down events, the feet have to be on the ground:
    residual(5)  = YBR_TD(3)  - lb*sin(YBR_TD(5)) - l*cos(YBR_TD(5)+YBR_TD(11));
    residual(6)  = YFR_TD(3)  + (1-lb)*sin(YFR_TD(5)) - l*cos(YFR_TD(5)+YFR_TD(13));
    % At the lift-off events, the feet also have to be on the ground:
    residual(7)  = YBR_LO(3)  - lb*sin(YBR_LO(5)) - l*cos(YBR_LO(5)+YBR_LO(11));
    residual(8)  = YFR_LO(3)  + (1-lb)*sin(YFR_LO(5)) - l*cos(YFR_LO(5)+YFR_LO(13));
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

    
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % Poincare section
    residual(end+1) = YAPEX(4);

    % Fix the Pitching Angle at Inf Inertia
    if Para(3)==Inf
        residual(end+1) = YAPEX(5);
    end

    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    
    
    % **********************************************************************
    % Constraints Application
    % **********************************************************************

    % Periodicity:
    residual(end+1:end+13) = Y(1,2:14).' - YAPEX(2:14); % x is not periodic

    
    % % symmetrical gait constraints
    % if tBL_TD > tBR_TD
    %     residual(end+1) = (tBL_TD - tBR_TD) - tAPEX/2;
    % else
    %     residual(end+1) = (tBR_TD - tBL_TD) - tAPEX/2;
    % end
    % 
    % if tFL_TD > tFR_TD
    %     residual(end+1) = (tFL_TD - tFR_TD) - tAPEX/2;
    % else
    %     residual(end+1) = (tFR_TD - tFL_TD) - tAPEX/2;
    % end
    
    
%     % Pacing Constraints
%     residual(end+1) = tBL_TD - tFL_TD;
%     residual(end+1) = tBR_TD - tFR_TD;

    wrappedTimingDiff = @(ta, tb) WrappedTimeDifference(ta, tb, tAPEX);
    if ismember('(BL,BR)', constraints)
        residual(end+1) = wrappedTimingDiff(tBL_TD, tBR_TD);
        residual(end+1) = wrappedTimingDiff(tBL_LO, tBR_LO);
    elseif ismember('(FL,FR)', constraints)
        residual(end+1) = wrappedTimingDiff(tFL_TD, tFR_TD);
        residual(end+1) = wrappedTimingDiff(tFL_LO, tFR_LO);
    elseif ismember('(BL,FL)', constraints)
        residual(end+1) = wrappedTimingDiff(tBL_TD, tFL_TD);
        residual(end+1) = wrappedTimingDiff(tBL_LO, tFL_LO);
    elseif ismember('(BR,FR)', constraints)
        residual(end+1) = wrappedTimingDiff(tBR_TD, tFR_TD);
        residual(end+1) = wrappedTimingDiff(tBR_LO, tFR_LO);
    elseif ismember('(BR,FL)', constraints)
        residual(end+1) = wrappedTimingDiff(tBR_TD, tFL_TD);
        residual(end+1) = wrappedTimingDiff(tBR_LO, tFL_LO);
    elseif ismember('(BL,FR)', constraints)
        residual(end+1) = wrappedTimingDiff(tBL_TD, tFR_TD);
        residual(end+1) = wrappedTimingDiff(tBL_LO, tFR_LO);
    end
    



    %**********************************************************************
    % Dynamics Function
    %**********************************************************************
    function dydt_ = ode(~,Y)
    % Extract individual states:
        x       = Y(1);
        dx      = Y(2);
        y       = Y(3);
        dy      = Y(4);
        phi     = Y(5);
        dphi    = Y(6);
        alphaBL  = Y(7);
        dalphaBL = Y(8);
        alphaFL  = Y(9);
        dalphaFL = Y(10);
        alphaBR  = Y(11);
        dalphaBR = Y(12);
        alphaFR  = Y(13);
        dalphaFR = Y(14);
        
        pos0 = [x;y];
        posB = pos0 + lb*[cos(phi + pi);sin(phi + pi)] ;
        posF = pos0 + (1-lb)*[cos(phi);sin(phi)] ;
         
        % Compute forces acting on the main body (only legs in contact
        % contribute): 

        BLforce = 0;
        FLforce = 0;
        BRforce = 0;
        FRforce = 0;
        
        if contactBL
            BLforce = (l- posB(2)/cos(alphaBL+phi))*kb;
        end
        if contactFL
            FLforce = (l- posF(2)/cos(alphaFL+phi))*kf;
        end
        if contactBR
            BRforce = (l- posB(2)/cos(alphaBR+phi))*kb;
        end
        if contactFR
            FRforce = (l- posF(2)/cos(alphaFR+phi))*kf;
        end
        
        Fx  = -BLforce*sin(alphaBL+phi) - FLforce*sin(alphaFL+phi)...
              -BRforce*sin(alphaBR+phi) - FRforce*sin(alphaFR+phi);
        Fy  =  BLforce*cos(alphaBL+phi) + FLforce*cos(alphaFL+phi)...
              +BRforce*cos(alphaBR+phi) + FRforce*cos(alphaFR+phi);
        Tor = -BLforce*lb*cos(alphaBL)  + FLforce*(1-lb)*cos(alphaFL) ...
              -BRforce*lb*cos(alphaBR)  + FRforce*(1-lb)*cos(alphaFR);

        % Compute main body acceleration:
        ddx   = Fx;
        ddy   = Fy-1;
        ddphi = Tor/J;
       
        AsvL = [x y phi alphaBL alphaFL dx dy dphi dalphaBL dalphaFL ddx ddy ddphi 0 0, lb]';  
        % Compute leg acceleration:
       
        if contactBL
            [dalphaBL,ddalphaBL] = Func_alphaB_VA_v2(AsvL);  
        else
            ddalphaBL = - ( Tor/J - Tor*lb*sin(alphaBL)/(J*l) ...
                         + Fx*cos(alphaBL + phi)/(M*l)...
                         + Fy*sin(alphaBL + phi)/(M*l)...
                         + alphaBL*ks/(l^2)... 
                         + dphi^2*lb*cos(alphaBL)/l);                       
        end
        
        if contactFL
            [dalphaFL,ddalphaFL] = Func_alphaF_VA_v2(AsvL);
        else
            ddalphaFL = - ( Tor/J + Tor*(1-lb)*sin(alphaFL)/(J*l)...
                         + Fx*cos(alphaFL + phi)/(M*l)...
                         + Fy*sin(alphaFL + phi)/(M*l)...
                         + alphaFL*ks/(l^2)...
                         - dphi^2*(1-lb)*cos(alphaFL)/l);
        end
        
        AsvR = [x y phi alphaBR alphaFR dx dy dphi dalphaBR dalphaFR ddx ddy ddphi 0 0, lb]';  
        % Compute leg angle acceleration:
       
        if contactBR
            [dalphaBR,ddalphaBR] = Func_alphaB_VA_v2(AsvR);  
        else
            ddalphaBR = - ( Tor/J - Tor*lb*sin(alphaBR)/(J*l) ...
                         + Fx*cos(alphaBR + phi)/(M*l)...
                         + Fy*sin(alphaBR + phi)/(M*l)...
                         + alphaBR*ks/(l^2)... 
                         + dphi^2*lb*cos(alphaBR)/l);                       
        end
        
        if contactFR
            [dalphaFR,ddalphaFR] = Func_alphaF_VA_v2(AsvR);
        else
            ddalphaFR = - ( Tor/J + Tor*(1-lb)*sin(alphaFR)/(J*l)...
                         + Fx*cos(alphaFR + phi)/(M*l)...
                         + Fy*sin(alphaFR + phi)/(M*l)...
                         + alphaFR*ks/(l^2)...
                         - dphi^2*(1-lb)*cos(alphaFR)/l);
        end
        
        
        dydt_ = [dx;ddx;dy;ddy;dphi;ddphi;...
                 dalphaBL;ddalphaBL;dalphaFL;ddalphaFL;...
                 dalphaBR;ddalphaBR;dalphaFR;ddalphaFR];
        
    end

end
%% Compute Stance Leg Dynamics
    function [dalphaB,ddalphaB] = Func_alphaB_VA_v2(in1)
    %Func_alphaB_VA_v2_V2
    %    [DALPHAB,DDALPHAB] = Func_alphaB_VA_v2_V2(IN1)

    %    This function was generated by the Symbolic Math Toolbox version 8.7.
    %    16-Feb-2023 22:36:05

    alphaB = in1(4,:);
    dalphaB = in1(9,:);
    ddphi = in1(13,:);
    ddx = in1(11,:);
    ddy = in1(12,:);
    dphi = in1(8,:);
    dx = in1(6,:);
    dy = in1(7,:);
    lb = in1(16,:);
    phi = in1(3,:);
    y = in1(2,:);
    t2 = cos(alphaB);
    t3 = sin(phi);
    t4 = alphaB+phi;
    t5 = alphaB.*2.0;
    t6 = alphaB.*3.0;
    t7 = dalphaB.^2;
    t8 = dphi.^2;
    t9 = phi.*2.0;
    t10 = phi.*3.0;
    t11 = cos(t4);
    t12 = sin(t4);
    t13 = phi+t4;
    t16 = t4.*2.0;
    dalphaB = -(dx+dphi.*y.*2.0+dx.*cos(t16)+dy.*sin(t16)-dphi.*lb.*t3-dphi.*lb.*sin(alphaB+t4))./(y.*2.0-lb.*t3.*2.0);
    if nargout > 1
        t18 = t4.*3.0;
        t14 = sin(t13);
        t15 = cos(t13);
        t17 = alphaB+t16;
        ddalphaB = -(ddx.*t11.*3.0+ddy.*t12+ddx.*cos(t18)+ddy.*sin(t18)+lb.*t8.*cos(t17)-ddphi.*lb.*sin(t17)+dalphaB.*dy.*t11.*8.0+dphi.*dy.*t11.*8.0-ddphi.*lb.*t14+ddphi.*t11.*y.*4.0-lb.*t2.*t7.*4.0-lb.*t2.*t8.*6.0+lb.*t7.*t15.*4.0+lb.*t8.*t15+t7.*t12.*y.*8.0+t8.*t12.*y.*8.0-dalphaB.*dphi.*lb.*t2.*1.2e+1+dalphaB.*dphi.*lb.*t15.*4.0+dalphaB.*dphi.*t12.*y.*1.6e+1)./(lb.*t14.*-2.0+t11.*y.*4.0+lb.*sin(alphaB).*2.0);
    end

    end
    function [dalphaF,ddalphaF] = Func_alphaF_VA_v2(in1)
    %FUNC_ALPHAF_VA_V2
    %    [DALPHAF,DDALPHAF] = FUNC_ALPHAF_VA_V2(IN1)

    %    This function was generated by the Symbolic Math Toolbox version 8.7.
    %    16-Feb-2023 22:36:08

    alphaF = in1(5,:);
    dalphaF = in1(10,:);
    ddphi = in1(13,:);
    ddx = in1(11,:);
    ddy = in1(12,:);
    dphi = in1(8,:);
    dx = in1(6,:);
    dy = in1(7,:);
    lb = in1(16,:);
    phi = in1(3,:);
    y = in1(2,:);
    t2 = cos(phi);
    t3 = sin(phi);
    t4 = alphaF+phi;
    t6 = lb-1.0;
    t5 = tan(t4);
    t8 = t3.*t6;
    t7 = t5.^2;
    t10 = -t8;
    t12 = t2.*t5.*t6;
    t16 = -1.0./(t8-y);
    t9 = t7+1.0;
    t14 = t10+y;
    t15 = -t12;
    t11 = dy.*t9;
    t13 = 1.0./t9;
    dalphaF = (t13.*(dx+dy.*t5-dphi.*(t10+t12+t9.*(t8-y))))./(t8-y);
    if nargout > 1
        t17 = -t9.*(t8-y);
        t18 = t5.*t9.*(t8-y).*-2.0;
        t19 = dalphaF.*t18;
        ddalphaF = (t13.*(ddx+dphi.*(t11+t19+dphi.*(t18+t2.*t6+t5.*t8-t2.*t6.*t9.*2.0)-dalphaF.*t2.*t6.*t9)-dalphaF.*(-t11+dphi.*(t2.*t6.*t9+t5.*t9.*(t8-y).*2.0)+dalphaF.*t5.*t9.*(t8-y).*2.0)+ddy.*t5-ddphi.*(t10+t12+t9.*(t8-y))+dy.*(dalphaF.*t9+dphi.*t9)))./(t8-y);
    end

    end
%%  Compute Ground Reaction Force
function [GRF,GRF_X,GRF_Y] = ComputeGRF(P,Y,T)

    tBL_TD = P(1);
    tBL_LO = P(2);
    tFL_TD = P(3);
    tFL_LO = P(4);
    tBR_TD = P(5);
    tBR_LO = P(6);
    tFR_TD = P(7);
    tFR_LO = P(8);
    k  = P(10);
    l  = P(13);
    lb = P(15);
    kr = P(16);
    
    kb = 2*k/(1+ 1/kr);
    kf = 2*k/(1+ kr);
    
    n = length(T);
    
    FBLx = zeros(n,1);
    FFLx = zeros(n,1);
    FBRx = zeros(n,1);
    FFRx = zeros(n,1);
    
    FBLy = zeros(n,1);
    FFLy = zeros(n,1);
    FBRy = zeros(n,1);
    FFRy = zeros(n,1);
    
    FBL = zeros(n,1);
    FFL = zeros(n,1);
    FBR = zeros(n,1);
    FFR = zeros(n,1);
    
    
    % Compute vertical GRF using the data   
    for  i = 1:n

        t_ = T(i);
        if ((t_>tBL_TD && t_<tBL_LO && tBL_TD<tBL_LO) || ((t_<tBL_LO || t_>tBL_TD) && tBL_TD>tBL_LO))
            contactBL = true;
        else
            contactBL = false;
        end
        if ((t_>tFL_TD && t_<tFL_LO && tFL_TD<tFL_LO) || ((t_<tFL_LO || t_>tFL_TD) && tFL_TD>tFL_LO))
            contactFL = true;
        else
            contactFL = false;
        end


        if ((t_>tBR_TD && t_<tBR_LO && tBR_TD<tBR_LO) || ((t_<tBR_LO || t_>tBR_TD) && tBR_TD>tBR_LO))
            contactBR = true;
        else
            contactBR = false;
        end
        if ((t_>tFR_TD && t_<tFR_LO && tFR_TD<tFR_LO) || ((t_<tFR_LO || t_>tFR_TD) && tFR_TD>tFR_LO))
            contactFR = true;
        else
            contactFR = false;
        end  

        y_ = Y(i,:);
        
        x        = y_(1);
        y        = y_(3);
        phi      = y_(5);        
        alphaBL   = y_(7);
        alphaFL   = y_(9);
        alphaBR   = y_(11);
        alphaFR   = y_(13);


        pos0 = [x;y];
        posB = pos0 + lb*[cos(phi + pi);sin(phi + pi)] ;
        posF = pos0 + (1-lb)*[cos(phi);sin(phi)] ;

        % Compute forces acting on the main body (only legs in contact
        % contribute): 
        
        if contactBL
            FBLx(i) = (l- posB(2)/cos(alphaBL+phi))*kb*sin(alphaBL+phi);
        end
        if contactFL
            FFLx(i) = (l- posF(2)/cos(alphaFL+phi))*kf*sin(alphaFL+phi);
        end 
        if contactBR
            FBRx(i) = (l- posB(2)/cos(alphaBR+phi))*kb*sin(alphaBR+phi);
        end
        if contactFR
            FFRx(i) = (l- posF(2)/cos(alphaFR+phi))*kf*sin(alphaFR+phi);
        end
              
        if contactBL
            FBLy(i) = (l- posB(2)/cos(alphaBL+phi))*kb*cos(alphaBL+phi);
        end
        if contactFL
            FFLy(i) = (l- posF(2)/cos(alphaFL+phi))*kf*cos(alphaFL+phi);
        end 
        if contactBR
            FBRy(i) = (l- posB(2)/cos(alphaBR+phi))*kb*cos(alphaBR+phi);
        end
        if contactFR
            FFRy(i) = (l- posF(2)/cos(alphaFR+phi))*kf*cos(alphaFR+phi);
        end
        
        if contactBL
            FBL(i) = (l- posB(2)/cos(alphaBL+phi))*kb;
        end
        if contactFL
            FFL(i) = (l- posF(2)/cos(alphaFL+phi))*kf;
        end 
        if contactBR
            FBR(i) = (l- posB(2)/cos(alphaBR+phi))*kb;
        end
        if contactFR
            FFR(i) = (l- posF(2)/cos(alphaFR+phi))*kf;
        end   

    end
    GRF_X = [FBLx FFLx FBRx FFRx];
    GRF_Y = [FBLy FFLy FBRy FFRy];
    GRF   = [FBL  FFL  FBR  FFR ];
end

%% helper: parse inputs (improved)
function [X, E, Para, constraints] = ParseTransitionInputs(varargin)
% Parses up to five numeric inputs (X_quad:13, E_quad:9, Para_quad:14, X_load:2, Para_load:6)
% plus an optional constraints struct/cell.

% Initialize outputs
X    = [];
E    = [];
Para = [];

constraints = {};

% Separate numeric arrays and constraints
nums = {};
for k = 1:numel(varargin)
    v = varargin{k};
    if isnumeric(v)
        nums{end+1} = v(:)';
    elseif isstruct(v) || iscell(v)
        constraints = v;
    else
        error('ParseTransitionInputs:InvalidType', 'Input %d has invalid type.', k);
    end
end

% Required lengths
L.X  = 13;
L.E  = 9;
L.P  = 7;
allLen = L.X + L.E + L.P;

% Helper to split combined vector
splitCombined = @(v, lenA, lenB) deal(v(1:lenA), v(lenA+1:lenA+lenB));

nNum = numel(nums);
if nNum == 1
    v = nums{1}; Ltot = numel(v);
    if Ltot ~= allLen
        error('ParseTransitionInputs:BadLength', 'Single input must have length %d.', allLen);
    end
    % split in fixed order: X, E, Para, X_load, Para_load
    idx = 0;
    X    = v(idx+1:idx+L.X);   idx = idx + L.X;
    E    = v(idx+1:idx+L.E);   idx = idx + L.E;
    Para = v(idx+1:idx+L.P);   % idx = idx + L.P;


elseif nNum <= 5
    % try to assign by matching lengths
    assigned = struct('X',false,'E',false,'P',false);
    for i = 1:numel(nums)
        v = nums{i}; lv = numel(v);
        switch lv
          case L.X
            if ~assigned.X
              X = v; assigned.X = true;
            end
          case L.E
            if ~assigned.E
              E = v; assigned.E = true;
            end
          case L.P
            if ~assigned.P
              Para = v; assigned.P = true;
            end
          otherwise
            % check for two-field combinations
            if ~assigned.X && ~assigned.E && lv == L.X+L.E
                [X,E] = splitCombined(v, L.X, L.E);
                assigned.X = true; assigned.E = true;

            elseif ~assigned.X && ~assigned.P && lv == L.X+L.P
                [X,Para] = splitCombined(v, L.X, L.P);
                assigned.X = true; assigned.P = true;

            elseif ~assigned.E && ~assigned.P && lv == L.E+L.P
                [E,Para] = splitCombined(v, L.E, L.P);
                assigned.E = true; assigned.P = true;
            else
                error('ParseTransitionInputs:BadLength', 'Unrecognized numeric input length %d.', lv);
            end
        end
    end

    % final check: all five must be assigned
    if ~all(struct2array(assigned))
        error('ParseTransitionInputs:Missing', 'Unable to assign all three numeric inputs.');
    end

else
    error('ParseTransitionInputs:TooMany', 'No more than 3 numeric inputs allowed.');
end
end


%% Real Timing Searching Function
function Eout = EnforceEventTimingQuad( X, E, Para, constraints )
    % wrap timings
    E_wrapped = EventTimingRegulation(E);

    % compute the full residual once, but skip re-entry of the E-solver
    r0 = Quadrupedal_ZeroFun_v2( X, E_wrapped, Para, constraints, 'skipSolve' );

    tol = 1e-9;
    if any(abs(r0(1:9)) > tol) % include the apex row r0(9) = dy(tAPEX)
        opts = optimset( ...
            'Algorithm','levenberg-marquardt', ...
            'ScaleProblem','jacobian', ...
            'Display','iter', ...
            'MaxFunEvals',10000, ...
            'MaxIter',1000, ...
            'TolFun',1e-9, ...
            'TolX',1e-12 );

        % build an anonymous that calls our new helper below
        funE = @(e) PhysicalResidual( e, X, Para, constraints);

        % zero only the physical/apex timing equations
        E_sol = fsolve(funE, E_wrapped, opts);
        Eout = EventTimingRegulation(E_sol(:)');
    else
        Eout = E_wrapped;
    end
end
function r9 = PhysicalResidual(e, X, Para, constr)
    % call the core with skipSolve
    residual = Quadrupedal_ZeroFun_v2( ...
              X, e, Para, constr, 'skipSolve' );
    % return only the first 8 residuals
    r9 = residual(1:9);
end

function dt = WrappedTimeDifference(t1, t2, T)
%WRAPPEDTIMEDIFFERENCE Centered circular timing difference on [0, T).
%
%   dt = WrappedTimeDifference(t1, t2, T) returns the shortest signed
%   difference between two timing values on a stride of duration T. When T
%   is invalid, the function falls back to the linear difference.

    if ~(isscalar(T) && isfinite(T) && T > 0)
        dt = t1 - t2;
        return;
    end

    dt = mod((t1 - t2) + 0.5*T, T) - 0.5*T;
end
