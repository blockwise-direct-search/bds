function run_bds_regression_suite()
%RUN_BDS_REGRESSION_SUITE Run the maintained BDS regression checks.
%
%   RUN_BDS_REGRESSION_SUITE() is the single entry point for the tests that
%   guard production BDS behavior. It runs the source-level unit tests, the
%   standalone tests under TESTS, the focused acceleration and stopping
%   checks, and the complete acceleration equivalence comparison.

tests_dir = fileparts(mfilename('fullpath'));
root_dir = fileparts(tests_dir);
old_path = path();
old_folder = pwd();
cleanup = onCleanup(@() restore_environment(old_path, old_folder));

addpath(fullfile(root_dir, 'src'));
addpath(tests_dir);
addpath(fullfile(tests_dir, 'competitors'));
cd(tests_dir);

unit_test_files = { ...
    fullfile(root_dir, 'src', 'unit_test.m'), ...
    fullfile(tests_dir, 'test_iseqiv_row_input.m'), ...
    fullfile(tests_dir, 'test_iseqiv_seed.m'), ...
    fullfile(tests_dir, 'test_scalar_function.m')};

for i = 1:numel(unit_test_files)
    results = runtests(unit_test_files{i});
    assert(~isempty(results) && all([results.Passed]), ...
        'BDS:RegressionSuiteUnitTestFailure', ...
        'At least one test failed in %s.', unit_test_files{i});
end

focused_verifiers = { ...
    @verify_bds_unknown_options, ...
    @verify_simplified_polling, ...
    @verify_bds_mp_defaults, ...
    @verify_bds_rolling_switches, ...
    @verify_bds_visit_schedule, ...
    @verify_serial_refactor, ...
    @verify_serial_boundaries, ...
    @verify_serial_stopping, ...
    @verify_bds_auto_alpha_init, ...
    @verify_solver_options, ...
    @verify_bds_momentum_duplicate, ...
    @verify_bds_without_acceleration_reference, ...
    @verify_function_value_reference, ...
    @verify_gradient_estimate_validity, ...
    @verify_gradient_stop_no_extra_evaluations, ...
    @verify_gradient_stopping_threshold, ...
    @verify_bds_benchmark_workflows, ...
    @verify_profile_workflow_mappings, ...
    @verify_lam_paper_exact, ...
    @verify_tsfsb_workflow_contracts, ...
    @verify_tsfsb_solver_configurations};

for i = 1:numel(focused_verifiers)
    focused_verifiers{i}();
end

verify_bds_acceleration();

fprintf('\nBDS_REGRESSION_SUITE_OK\n');
clear cleanup

end

function verify_simplified_polling()
% Exercise the same comparison as the S2MPJ workflow without external problems.

% The first trial improves the value by only 0.75*eps. The compact solver
% must also try the opposite direction before accepting a step.
fun = @(x) eps * (x(1)^4 - 3*x(1)^2 + 1.25*x(1));
xhist = iseqiv_simplified(fun, 0);
assert(isequal(xhist(:, 1:3), [0, 1, -1]));

% Check both small-step termination and exhaustion of the evaluation budget.
[xhist, exitflag] = iseqiv_simplified(@(x) 1, zeros(2, 1));
assert(size(xhist, 2) == 81 && exitflag == 3);
[xhist, exitflag] = iseqiv_simplified(@(x) -x(1), 0);
assert(size(xhist, 2) == 500 && exitflag == 1);

iseqiv_simplified(@(x) (x(1) + 2)^2 + (x(2) - 3)^2, zeros(2, 1));

end

function restore_environment(old_path, old_folder)

path(old_path);
cd(old_folder);

end
