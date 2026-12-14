function [xhist, exitflag] = iseqiv_simplified(fun, x0)
%ISEQIV_SIMPLIFIED Check cyclic BDS against the compact two-output implementation.
%
%   Record the calls to FUN independently of the solvers' output interfaces.
%   Repeated evaluations and their order are part of the comparison. XHIST
%   and EXITFLAG are returned for additional checks on the full solver.

% The compact code uses the same sufficient decrease test throughout and
% performs no search acceleration. Its other settings match the BDS defaults.
options.reduction_factor = [eps, eps, eps];
options.use_search_acceleration = false;

n = numel(x0);
points = zeros(n, 500*n);
values = zeros(1, 500*n);
nf = 0;
[xopt, fopt, exitflag, output] = bds(@record_evaluation, x0, options);
assert(output.funcCount == nf, 'BDS:IncorrectFunctionCount', ...
    'BDS reported %d evaluations but made %d calls.', output.funcCount, nf);
xhist = points(:, 1:nf);
fhist = values(1:nf);

nf = 0;
[xsimple, fsimple] = bds_simplified(@record_evaluation, x0);
assert(nf == output.funcCount, 'BDS:SimplifiedCountMismatch', ...
    'BDS made %d calls and simplified BDS made %d.', output.funcCount, nf);
if ~isequaln(xhist, points(:, 1:nf)) || ~isequaln(fhist, values(1:nf))
    for k = 1:nf
        assert(isequaln(xhist(:, k), points(:, k)) && isequaln(fhist(k), values(k)), ...
            'BDS:SimplifiedTraceMismatch', 'The solvers first differ at evaluation %d.', k);
    end
end
assert(isequaln(xopt, xsimple) && isequaln(fopt, fsimple), ...
    'BDS:SimplifiedResultMismatch', 'The solvers returned different points or values.');

    function f = record_evaluation(x)
        nf = nf + 1;
        points(:, nf) = x;
        f = fun(x);
        values(nf) = f;
    end

end
