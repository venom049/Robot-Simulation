function tests=test_export
tests=functiontests(localfunctions);
end

function testActualExport(t)
folder=tempname; mkdir(folder); cleanup=onCleanup(@()rmdir(folder,'s')); %#ok<NASGU>
oldVideo=fullfile(folder,'palletizer_demo.mp4'); fid=fopen(oldVideo,'w'); fprintf(fid,'old task video'); fclose(fid);
m=pallet.model(); cfg=pallet.defaultConfig(); sc=pallet.scene(cfg,m); tr=pallet.planTask(sc,m,cfg);
summary=pallet.exportResults(tr,sc,m,folder);
data=readtable(fullfile(folder,'task_trajectory.csv'));
verifyEqual(t,height(data),numel(tr.t));
verifyEqual(t,data.placed_boxes(end),6);
verifyEqual(t,data.x_m,tr.p(:,1),'AbsTol',1e-12);
verifyEqual(t,summary.boxCount,6);
verifyEqual(t,numel(dir(fullfile(folder,'*.png'))),4);
verifyTrue(t,isfile(fullfile(folder,'summary.json')));
verifyFalse(t,isfile(oldVideo));
verifyEqual(t,numel(dir(fullfile(folder,'previous_exports','*','palletizer_demo.mp4'))),1);
end
