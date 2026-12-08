function summary=run_demo()
%RUN_DEMO Generate verified task data and plots without opening the GUI.
root=fileparts(mfilename('fullpath')); addpath(root);
m=pallet.model(); cfg=pallet.defaultConfig(); sc=pallet.scene(cfg,m);
tr=pallet.planTask(sc,m,cfg);
summary=pallet.exportResults(tr,sc,m,fullfile(root,'output','simulation'));
disp(summary);
end
