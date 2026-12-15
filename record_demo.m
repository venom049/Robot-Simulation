function filename=record_demo(folder)
%RECORD_DEMO Render a 20 second overview; captions retain simulation time.
root=fileparts(mfilename('fullpath')); addpath(root);
if nargin<1, folder=fullfile(root,'output','simulation'); end
if ~isfolder(folder), mkdir(folder); end
datafile=fullfile(folder,'simulation.mat');
if isfile(datafile)
    data=load(datafile,'tr','sc','m'); tr=data.tr; sc=data.sc; m=data.m;
else
    m=pallet.model(); cfg=pallet.defaultConfig(); sc=pallet.scene(cfg,m); tr=pallet.planTask(sc,m,cfg);
end
filename=fullfile(folder,'palletizer_demo.mp4');
modeLabel='自编程序'; if isfield(m,'robot'), modeLabel='RVC1 工具箱'; end
c=pallet.theme();
fig=figure('Color',c.paper,'Position',[60 60 1200 800],'Visible','off','MenuBar','none','ToolBar','none','PaperPositionMode','auto');
figCleanup=onCleanup(@()closeFigure(fig)); %#ok<NASGU>
ax=axes(fig); h=pallet.drawScene(ax,m,sc,tr.q(1,:),0,0);
set(h.fullPath,'XData',tr.p(:,1),'YData',tr.p(:,2),'ZData',tr.p(:,3));
writer=VideoWriter(filename,'MPEG-4'); writer.FrameRate=15; writer.Quality=90;
open(writer); writerCleanup=onCleanup(@()close(writer)); %#ok<NASGU>
times=linspace(0,tr.t(end),300);
for k=1:numel(times)
    i=find(tr.t<=times(k),1,'last');
    h=pallet.drawScene(ax,m,sc,tr.q(i,:),tr.held(i),tr.placed(i),h);
    set(h.trace,'XData',tr.p(1:i,1),'YData',tr.p(1:i,2),'ZData',tr.p(1:i,3));
    title(ax,sprintf('%s | 智能码垛 | %d / %d 已码放 | 仿真 %.1f / %.1f s\n%s · 压缩时间演示', ...
        modeLabel,tr.placed(i),sc.cfg.count,tr.t(i),tr.t(end),tr.phase(i)), 'FontName','Microsoft YaHei');
    drawnow; writeVideo(writer,print(fig,'-RGBImage','-r100'));
end
fprintf('Video saved: %s\n',filename);
end

function closeFigure(fig)
if isgraphics(fig), close(fig); end
end
