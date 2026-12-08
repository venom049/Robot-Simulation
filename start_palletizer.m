function app=start_palletizer()
%START_PALLETIZER Launch the self-written robotics coursework application.
root=fileparts(mfilename('fullpath')); addpath(root);
app=palletizer_gui('on');
end
