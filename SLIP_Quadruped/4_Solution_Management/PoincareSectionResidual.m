function r = PoincareSectionResidual(Z, Para, sec)
%POINCARESECTIONRESIDUAL Evaluate the orbit residual in the selected section.
%   R = PoincareSectionResidual(Z, Para, SEC) evaluates the v2 residual for
%   Z = [X(1:13); E(1:9)] at its supplied event times and period.
%   Apex sections use the complete residual. An event section fixes its
%   own event time to exactly zero and drops row 9, the end state's dy.
%   All event foot-height, pitch (for J = Inf) and closure rows are kept.
%
%   See also PoincareSection, Quadrupedal_ZeroFun_v2.

    sec = PoincareSection(sec);
    Z = Z(:); Para = Para(:);
    if numel(Z) ~= 22 || numel(Para) ~= 7
        error('PoincareSectionResidual:InvalidInput', ...
            'Z must have 22 entries [X;E] and Para 7 entries.');
    end
    if sec.EventIndex ~= 0 && Z(13 + sec.EventIndex) ~= 0
        error('PoincareSectionResidual:OffSection', ...
            'The time of %s must be exactly zero.', sec.Label);
    end
    r = Quadrupedal_ZeroFun_v2(Z(1:13).', Z(14:22).', Para.', 'skipSolve');
    r = r(:);
    if sec.EventIndex ~= 0
        r(9) = [];
    end
end
