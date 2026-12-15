function summary=exportResults(tr,sc,m,folder)
%EXPORTRESULTS Actual numeric data and independently rerunnable plots.
if ~isfolder(folder), mkdir(folder); end
% A new task invalidates derived video/screenshots. Preserve, but separate,
% previous media so it cannot be mistaken for the new trajectory export.
archive='';
for filename={'palletizer_demo.mp4','gui_snapshot.png','video_preview.png'}
    old=fullfile(folder,filename{1});
    if isfile(old)
        if isempty(archive)
            parent=fullfile(folder,'previous_exports'); if ~isfolder(parent), mkdir(parent); end
            archive=tempname(parent); mkdir(archive);
        end
        movefile(old,fullfile(archive,filename{1}));
    end
end
data=pallet.comparison(m,sc); ws=pallet.workspace(m,12000);
save(fullfile(folder,'simulation.mat'),'tr','sc','m','data','ws');
names=["time_s","phase","held_box","placed_boxes",compose('q%d_rad',1:6), ...
    compose('qd%d_rad_s',1:6),compose('qdd%d_rad_s2',1:6),"x_m","y_m","z_m", ...
    "vx_m_s","vy_m_s","vz_m_s","ax_m_s2","ay_m_s2","az_m_s2"];
tab=[table(tr.t,tr.phase,tr.held,tr.placed,'VariableNames',cellstr(names(1:4))), ...
    array2table([tr.q tr.qd tr.qdd tr.p tr.v tr.acc],'VariableNames',cellstr(names(5:end)))];
writetable(tab,fullfile(folder,'task_trajectory.csv'),'Encoding','UTF-8');
for k=1:3
    a=data{k}; tab=array2table([a.t a.q a.qd a.qdd a.p a.v a.acc]);
    tab.Properties.VariableNames=cellstr(["time_s",names(5:end)]);
    writetable(tab,fullfile(folder,char(a.method+"_comparison.csv")),'Encoding','UTF-8');
end
c=pallet.theme();
fig=figure('Visible','off','Color',c.paper,'Position',[50 50 1250 850]); cleanup=onCleanup(@()close(fig)); %#ok<NASGU>
layout=tiledlayout(fig,2,2,'Padding','compact'); ax=gobjects(4,1);
for k=1:4, ax(k)=nexttile(layout); end
caption='同一 PTP 任务 / 相同 4 s 时间 / 三种自编插补';
if isfield(m,'robot'), caption='同一 PTP / 五次 jtraj + 自编三次与七段 S / 工具箱运动学'; end
pallet.plotComparison(ax,data); title(layout,caption,'FontName','Microsoft YaHei');
exportgraphics(fig,fullfile(folder,'trajectory_comparison.png'),'Resolution',160,'BackgroundColor',c.paper);
clf(fig); layout=tiledlayout(fig,3,1,'Padding','compact');
values={tr.q*180/pi,tr.qd*180/pi,tr.qdd*180/pi}; labels={'关节角 / °','角速度 / °/s','角加速度 / °/s²'};
for k=1:3
    ax=nexttile(layout); lines=plot(ax,tr.t,values{k}); pallet.styleJoints(lines,numel(tr.t)); grid(ax,'on'); ylabel(ax,labels{k}); ax.FontName='Microsoft YaHei';
    if k==1, legend(ax,compose('J%d',1:6),'Location','northoutside','Orientation','horizontal'); end
    pallet.styleAxes(ax);
end
xlabel(ax,'时间 / s'); title(layout,'完整码垛任务的六关节曲线','FontName','Microsoft YaHei');
exportgraphics(fig,fullfile(folder,'joint_profiles.png'),'Resolution',160,'BackgroundColor',c.paper);
clf(fig); ax=axes(fig); scatter3(ax,ws.points(:,1),ws.points(:,2),ws.points(:,3),3,ws.points(:,3),'filled');
axis(ax,'equal'); grid(ax,'on'); xlabel(ax,'X / m'); ylabel(ax,'Y / m'); zlabel(ax,'Z / m'); view(ax,38,25); colormap(ax,c.heightMap); pallet.styleAxes(ax);
title(ax,sprintf('关节限位工作空间 | %d 样本 | 最大水平半径 %.2f m',ws.sampleCount,ws.maxHorizontalRadius),'FontName','Microsoft YaHei');
exportgraphics(fig,fullfile(folder,'workspace.png'),'Resolution',160,'BackgroundColor',c.paper);
clf(fig); ax=axes(fig); h=pallet.drawScene(ax,m,sc,tr.q(end,:),0,sc.cfg.count);
set(h.fullPath,'XData',tr.p(:,1),'YData',tr.p(:,2),'ZData',tr.p(:,3));
title(ax,sprintf('码垛完成 / %d 个箱体 / %.1f s',sc.cfg.count,tr.duration),'FontName','Microsoft YaHei');
exportgraphics(fig,fullfile(folder,'completed_scene.png'),'Resolution',160,'BackgroundColor',c.paper);
summary=struct('robot',m.name,'modelCommit',m.sourceCommit,'nominalReach_m',m.nominalReach, ...
    'sourceShelfLevels_m',sc.levels,'boxCount',sc.cfg.count,'duration_s',tr.duration,'samples',tr.sampleCount, ...
    'arcCount',tr.arcCount,'maxPoseResidual',tr.maxPoseError,'maxJointSpeedRatio',tr.maxJointSpeedRatio, ...
    'maxJointAccelerationRatio',tr.maxJointAccelerationRatio,'horizontalReach_m',ws.maxHorizontalRadius, ...
    'collisionCheck','sampled links, offset fixture, suction disk and carried box; no detected collisions', ...
    'scope','self-written kinematics and planning; no toolbox comparison or ADAMS dynamics yet');
if isfield(m,'robot')
    summary.backend=m.backend;
    summary.scope='RTB9 DH fkine/jacob0, bundled ikine.m-new, jtraj; shared custom cubic/S/rounded CP; no ADAMS dynamics';
end
fid=fopen(fullfile(folder,'summary.json'),'w','n','UTF-8'); cleanupFile=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,'%s',jsonencode(summary,'PrettyPrint',true));
end
