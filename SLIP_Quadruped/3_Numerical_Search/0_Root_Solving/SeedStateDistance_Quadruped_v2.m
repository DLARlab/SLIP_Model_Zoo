function distance = SeedStateDistance_Quadruped_v2(XA, XB)
%SEEDSTATEDISTANCE_QUADRUPED_V2 Distance of two seeds in the 13 states.
%   D = SeedStateDistance_Quadruped_v2(XA, XB) = norm(XB(1:13) - XA(1:13)),
%   the "state radius" between the two seeds of a continuation pair (event
%   timings, entries 14-22, are not counted).

    distance = norm(XB(1:13) - XA(1:13));
end
