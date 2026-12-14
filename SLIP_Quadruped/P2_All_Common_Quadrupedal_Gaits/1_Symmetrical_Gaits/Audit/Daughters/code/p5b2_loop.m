function p5b2_loop(file)
%P5B2_LOOP Find where a branch first returns within 1e-3 (signature) of its own earlier columns.
s = load(file); sig = s.signature; n = size(sig, 2);
steps = vecnorm(diff(sig, 1, 2)); fprintf('columns %d, median step %.3g, max step %.3g\n', n, median(steps, 'omitnan'), max(steps));
first = NaN;
for i = 31:n
    d = vecnorm(sig(:, 1:i-30) - sig(:, i));
    [m, j] = min(d);
    if m <= 1e-3 && isnan(first)
        first = i; fprintf('first return: column %d within %.3g of column %d\n', i, m, j);
    end
    if mod(i, 250) == 0, fprintf('column %d: nearest earlier column %d at %.3g\n', i, j, m); end
end
end
