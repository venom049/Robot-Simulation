function results = run_tests()
%RUN_TESTS Run the project's mathematical, task and GUI tests.
root=fileparts(mfilename('fullpath')); addpath(root);
results=runtests(fullfile(root,'tests'));
disp(table(results));
assertSuccess(results);
end
