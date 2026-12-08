function filename=record_toolbox_demo()
%RECORD_TOOLBOX_DEMO Render the exported RTB task, preserving self-written output.
root=fileparts(mfilename('fullpath')); addpath(root); setup_robotics_toolbox;
folder=fullfile(root,'output','toolbox');
if ~isfile(fullfile(folder,'simulation.mat')), run_toolbox_demo; end
filename=record_demo(folder);
end
