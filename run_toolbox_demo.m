function summary=run_toolbox_demo()
%RUN_TOOLBOX_DEMO Run the same ABB/rack task using the course toolbox.
root=fileparts(mfilename('fullpath')); addpath(root); setup_robotics_toolbox;
m=pallet.toolboxModel(); cfg=pallet.defaultConfig(); sc=pallet.scene(cfg,m);
tr=pallet.planTask(sc,m,cfg); folder=fullfile(root,'output','toolbox');
summary=pallet.exportResults(tr,sc,m,folder);
report=pallet.verifyToolbox(folder); disp(summary); disp(report.metrics);
fig=figure('Visible','off','Color','w','Position',[50 50 1000 760]); clean=onCleanup(@()close(fig)); %#ok<NASGU>
m.robot.plot(tr.q(1,:),'workspace',[-1.8 1.8 -1.8 1.8 -.1 2.2], ...
    'notiles','floorlevel',0,'noshadow','noname','nowrist','nojoints','delay',0);
title('ABB IRB 1600 / RTB9 SerialLink 标准 DH 模型','FontName','Microsoft YaHei');
exportgraphics(fig,fullfile(folder,'toolbox_dh_model.png'),'Resolution',150);
end
