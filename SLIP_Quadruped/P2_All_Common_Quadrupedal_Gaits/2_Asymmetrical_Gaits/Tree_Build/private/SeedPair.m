function [X1, X2] = SeedPair(results, seedIndex, P, cfg)
%SEEDPAIR Take one branch column and find the second seed at the build radius.
    X1 = results(1:22, seedIndex);
    seed = struct('X', X1, 'Para', P, 'results', results, 'index', seedIndex);
    X2 = SeedAtRadius_Quadruped_v2(seed, cfg.radius, cfg.solver);
end
