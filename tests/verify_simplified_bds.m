function verify_simplified_bds(parameters)
%VERIFY_SIMPLIFIED_BDS Compare cyclic BDS and simplified BDS on S2MPJ.
%
%   By default, check five perturbed starts per unconstrained problem of
%   dimension 1 through 10. Set parameters.n_runs to the first run index,
%   num_random to the number of runs, and parallel to enable parallel tests.
%   Set problem_name, i_run and yw to reproduce a particular weekly test.
%
% Coded by LI Haitian (hai-tian.li@connect.polyu.hk) and Zaikun ZHANG (zhangzaikun@mail.sysu.edu.cn).
%
% Started: Nov 2023
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

if nargin < 1
    parameters = struct();
end

old_path = path();
cleanup = onCleanup(@() path(old_path));
tests_dir = fileparts(mfilename('fullpath'));
addpath(fullfile(fileparts(tests_dir), 'src'), fullfile(tests_dir, 'competitors'));

if isfield(parameters, 'yw')
    yw = parameters.yw;
elseif isfield(parameters, 'seed')
    yw = parameters.seed;
else
    yw = year_week('Asia/Shanghai');
end
fprintf('YW = %d\n', yw);

if isfield(parameters, 'problem_name')
    verify_problem(parameters.problem_name, 1, parameters.i_run, yw);
    return
end

% Get list of problems
if isfield(parameters, "ptype")
    options_s2mpj.ptype = parameters.ptype;
else
    options_s2mpj.ptype = "u";
end

if isfield(parameters, "mindim")
    options_s2mpj.mindim = parameters.mindim;
else
    options_s2mpj.mindim = 1;
end

if isfield(parameters, "maxdim")
    options_s2mpj.maxdim = parameters.maxdim;
else
    options_s2mpj.maxdim = 10;
end

% DEVGLA1 evaluates a noninteger power of its second variable. Polling can
% make that variable negative, producing complex objective values outside
% the real-valued solver contract and platform-dependent comparison paths.
blacklist = ["DEVGLA1",...
    "DIAMON2DLS",...
    "DIAMON2D",...
    "DIAMON3DLS",...
    "DIAMON3D",...
    "DMN15102LS",...
    "DMN15102",...
    "DMN15103LS",...
    "DMN15103",...
    "DMN15332LS",...
    "DMN15332",...
    "DMN15333LS",...
    "DMN15333",...
    "DMN37142LS",...
    "DMN37142",...
    "DMN37143LS",...
    "DMN37143",...
    "ROSSIMP3_mp"];
blacklist_time_consuming = ["BAmL1SPLS",...
    "FBRAIN3LS",...
    "GAUSS1LS",...
    "GAUSS2LS",...
    "GAUSS3LS",...
    "HYDC20LS",...
    "HYDCAR6LS",...
    "LUKSAN11LS",...
    "LUKSAN12LS",...
    "LUKSAN13LS",...
    "LUKSAN14LS",...
    "LUKSAN17LS",...
    "LUKSAN21LS",...
    "LUKSAN22LS",...
    "METHANB8LS",...
    "METHANL8LS",...
    "SPINLS",...
    "VESUVIALS",...
    "VESUVIOLS",...
    "VESUVIOULS",...
    "YATP1CLS"];
problem_names = s2mpj_select(options_s2mpj);
problem_names = problem_names(~ismember(problem_names, [blacklist, blacklist_time_consuming]));
num_problems = numel(problem_names);
fprintf("We will load %d problems of type %s with dimension in [%d, %d]\n\n", ...
    num_problems, options_s2mpj.ptype, options_s2mpj.mindim, options_s2mpj.maxdim);

if ~isfield(parameters, "parallel")
    parallel = get_default_profile_options("parallel");
else
    parallel = parameters.parallel;
end

if ~isfield(parameters, "n_runs")
    n_runs = 1;
else
    n_runs = parameters.n_runs;
end

if ~isfield(parameters, "num_random")
    num_random = 5;
else
    num_random = parameters.num_random;
end

runs = n_runs:n_runs+num_random-1;
if parallel
    parfor i_problem = 1:num_problems
        verify_problem(problem_names(i_problem), i_problem, runs, yw);
    end
else
    for i_problem = 1:num_problems
        verify_problem(problem_names(i_problem), i_problem, runs, yw);
    end
end

end

function verify_problem(name, i_problem, runs, yw)

p = s2mpj_wrapper(s2mpj_load(char(name)));
for i_run = runs
    fprintf("%d(%d). %s\n", i_problem, i_run, p.name);
    % Use the same weekly perturbation in serial and parallel runs without
    % changing the caller's random number stream.
    seed = max(0, min(2^32 - 1, sum(char(p.name)) + numel(p.x0) + i_run + yw));
    stream = RandStream('mt19937ar', 'Seed', seed);
    x0 = p.x0 + 0.5 * randn(stream, size(p.x0));
    try
        iseqiv_simplified(p.objective, x0);
    catch exception
        fprintf(2, 'Failed on %s, run %d, YW = %d.\n', p.name, i_run, yw);
        rethrow(exception);
    end
end

end
