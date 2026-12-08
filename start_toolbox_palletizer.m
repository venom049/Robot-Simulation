function app=start_toolbox_palletizer()
%START_TOOLBOX_PALLETIZER Start directly in RVC1 toolbox mode.
root=fileparts(mfilename('fullpath')); addpath(root); setup_robotics_toolbox;
app=palletizer_gui('on','toolbox');
end
