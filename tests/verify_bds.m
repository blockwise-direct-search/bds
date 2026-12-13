function verify_bds(parameters)
% This function compares production BDS with its pre-acceleration NORMA baseline, verifying whether
% they produce consistent results on S2MPJ problems with search acceleration disabled.
%
% where
% - `Algorithm` is the name of the algorithm to test: "cbds", "pbds", "ds", or "rbds".
%   If it is not provided, then the default algorithm of BDS is used.
% - `problem_names` are the names of the problems to test.
% - `n_runs` is the index of the first random run in iseqiv.m. Default is 1.
% - `num_random` is the number of random runs in iseqiv.m. Default is 20.
% - `parallel` is either true or false, which means whether to test the problems parallelly.
% - `problem_type` can only be "u" now, indicating the problem type to test.
% - `use_tough_problems` controls whether randomized noise and failed/nonfinite evaluations are
%   introduced. It defaults to true.
% - `disable_target_stopping` forces ftarget to -Inf. It defaults to false.
% - `default_expand` supplies the expansion factor unless a random test explicitly overrides it.
%
% Coded by LI Haitian (hai-tian.li@connect.polyu.hk) and Zaikun ZHANG (zhangzaikun@mail.sysu.edu.cn).
%
% Started: Nov 2023
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


% % Record the current path.
% oldpath = path();
% % Restore the "right out of the box" path of MATLAB.
% restoredefaultpath;
% Record the current directory.
old_dir = pwd();

exception = [];

% Set options to an empty structure if it is not provided.
if nargin < 1
    parameters = struct();
end

try

    % Compile the version of norma.
    path_norma = locate_norma();
    path_verify_bds = fileparts(mfilename('fullpath'));
    cd(path_norma{1});
    setup
    cd(path_verify_bds);

    % % Compile the version of modern repository.
    path_root = fileparts(path_verify_bds);
    cd(path_root);
    setup
    cd(path_verify_bds);

    solvers = {@run_bds_without_acceleration, @run_norma};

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

    blacklist = ["DIAMON2DLS",...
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
    problem_names_orig = s2mpj_select(options_s2mpj);
    problem_names = [];
    for i = 1:length(problem_names_orig)
        if ~ismember(problem_names_orig(i), blacklist) && ...
                ~ismember(problem_names_orig(i), blacklist_time_consuming)
            problem_names = [problem_names, problem_names_orig(i)];
        end
    end

    % Record `olddir` in `options` so that we can come back to `olddir` during `isequiv` if
    % necessary (for example, when a single test fails).
    parameters.olddir = old_dir;
    
    fprintf("We will load %d problems\n\n", length(problem_names))

    % Get the number of problems.
    num_problems = length(problem_names);

    if isfield(parameters, 'prec')
        prec = parameters.prec;
    else
        prec = 0;
    end

    if ~isfield(parameters, "parallel")
        parallel = get_default_profile_options("parallel");
    else
        parallel = parameters.parallel;
    end
    parameters.sequential = ~parallel;

    if ~isfield(parameters, "n_runs")
        n_runs = 1;
    else
        n_runs = parameters.n_runs;
    end

    if ~isfield(parameters, "num_random")
        num_random = 20;
    else
        num_random = parameters.num_random;
    end

    if isfield(parameters, 'single_test')
        single_test = parameters.single_test;
    else
        single_test = (num_random == 1);
    end
    
    if parallel
        parfor i_problem = 1:num_problems
            problem_info = s2mpj_load(char(problem_names(i_problem)));
            p = s2mpj_wrapper(problem_info);
            p.objective = @(x) real_objective(problem_info, x);
            for i_run = n_runs:n_runs+num_random-1
                fprintf("%d(%d). %s\n", i_problem, i_run, p.name);
                iseqiv(solvers, p, i_run, single_test, prec, parameters);
            end
        end
    else
        for i_problem = 1:num_problems
            problem_info = s2mpj_load(char(problem_names(i_problem)));
            p = s2mpj_wrapper(problem_info);
            p.objective = @(x) real_objective(problem_info, x);
            for i_run = n_runs:n_runs+num_random-1
                fprintf("%d(%d). %s\n", i_problem, i_run, p.name);
                iseqiv(solvers, p, i_run, single_test, prec, parameters);
            end
        end
    end

catch exception

    % Do nothing for the moment.

end

% Go back to the original directory.
cd(old_dir);

if ~isempty(exception)  % Rethrow any exception caught above.
    rethrow(exception);
end

end

function f = real_objective(problem, x)

% Some S2MPJ functions return complex values outside their real domain.
% Give both solvers the same real-valued objective, including at those points.
f = problem.fun(x);
if ~isreal(f)
    f = inf;
end

end

function [xopt, fopt, exitflag, output] = run_norma(fun, x0, options)

% Match the production visit schedule without changing the NORMA defaults.
options = frozen_rbds_options(options);
if isfield(options, 'Algorithm') && strcmpi(options.Algorithm, 'pbds')
    options.permuting_period = 1;
end
[xopt, fopt, exitflag, output] = bds_norma(fun, x0, options);

end

function [xopt, fopt, exitflag, output] = run_bds_without_acceleration(fun, x0, options)

options.use_search_acceleration = false;
[xopt, fopt, exitflag, output] = bds(fun, x0, options);

end
