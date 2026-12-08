function results=run_toolbox_tests()
%RUN_TOOLBOX_TESTS Separate from run_tests: the self-written suite stays standalone.
root=fileparts(mfilename('fullpath')); addpath(root); setup_robotics_toolbox;
results=runtests(fullfile(root,'tests','toolbox')); disp(table(results)); assertSuccess(results);
end
