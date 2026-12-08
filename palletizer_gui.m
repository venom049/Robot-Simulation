function app=palletizer_gui(visible,backend)
%PALLETIZER_GUI Shared scene/UI with optional course Robotics Toolbox backend.
if nargin<1, visible='on'; end
if nargin<2, backend='self'; end
root=fileparts(mfilename('fullpath')); m=pallet.model(); cfg=pallet.defaultConfig();
if strcmp(backend,'toolbox'), m=pallet.toolboxModel(); end
verification=[];
sc=pallet.scene(cfg,m); q=homePose(); plan=[]; index=1; held=0; placed=0; busy=false; lastError="";
baseTime=0; clockToken=[]; sceneHandles=[];
bg=[.965 .976 .988]; ink=[.10 .16 .24]; blue=[.12 .35 .65]; green=[.04 .47 .36];
fig=uifigure('Name','PALLET / 六轴智能码垛仿真','Position',[40 45 1400 900],'Visible',visible,'Color',bg);
rootLayout=uigridlayout(fig,[3 2],'RowHeight',{62,'1x',36},'ColumnWidth',{304,'1x'},'Padding',[14 12 14 10],'RowSpacing',10,'ColumnSpacing',12,'BackgroundColor',bg);
header=uigridlayout(rootLayout,[1 3],'ColumnWidth',{360,'1x',220},'BackgroundColor',ink,'Padding',[20 8 16 8]);
header.Layout.Row=1; header.Layout.Column=[1 2];
uilabel(header,'Text','PALLET  /  智能码垛实验台','FontSize',22,'FontWeight','bold','FontColor',[1 1 1]);
modeLabel=uilabel(header,'Text','','FontSize',13,'FontColor',[.77 .84 .92]);
backendDrop=uidropdown(header,'Items',{'自编程序','工具箱 / RVC1 · RTB9'},'ItemsData',{'self','toolbox'}, ...
    'Value',backend,'ValueChangedFcn',@onBackend,'Tooltip','选择计算模式；切换后需重新规划');
updateModeLabel();
left=uitabgroup(rootLayout); left.Layout.Row=2; left.Layout.Column=1;
taskTab=uitab(left,'Title','码垛设置','BackgroundColor','w'); jointTab=uitab(left,'Title','手动关节','BackgroundColor','w');
controls=uigridlayout(taskTab,[16 2],'RowHeight',[{44},repmat({28},1,8),{38,34,34,26,50,64,'1x'}], ...
    'ColumnWidth',{120,'1x'},'Padding',[14 10 14 10],'RowSpacing',8,'BackgroundColor','w');
note=uilabel(controls,'Text','货架取货 → 工作台码垛','FontWeight','bold','FontSize',14); note.Layout.Column=[1 2];
fields=struct(); fields.count=field('箱体数量',cfg.count,[6 12],2);
fields.columns=field('每层列数',cfg.columns,[1 4],3); fields.rows=field('每层行数',cfg.rows,[1 3],4);
fields.length=field('箱长 / m',cfg.box(1),[.06 .18],5); fields.width=field('箱宽 / m',cfg.box(2),[.06 .16],6);
fields.height=field('箱高 / m',cfg.box(3),[.05 .16],7); fields.speed=field('搬运速度 / m/s',cfg.speed,[.05 .50],8);
fields.clearance=field('安全抬升 / m',cfg.clearance,[.15 .30],9);
planButton=uibutton(controls,'Text','规划完整码垛任务','FontWeight','bold','BackgroundColor',blue,'FontColor','w','ButtonPushedFcn',@onPlan);
planButton.Layout.Row=10; planButton.Layout.Column=[1 2];
playButton=uibutton(controls,'Text','播放','BackgroundColor',green,'FontColor','w','Enable','off','ButtonPushedFcn',@onPlay); playButton.Layout.Row=11;
pauseButton=uibutton(controls,'Text','暂停','Enable','off','ButtonPushedFcn',@onPause); pauseButton.Layout.Row=11; pauseButton.Layout.Column=2;
resetButton=uibutton(controls,'Text','复位','ButtonPushedFcn',@onReset); resetButton.Layout.Row=12;
exportButton=uibutton(controls,'Text','导出数据与图片','Enable','off','ButtonPushedFcn',@onExport); exportButton.Layout.Row=12; exportButton.Layout.Column=2;
lab=uilabel(controls,'Text','演示播放倍率'); lab.Layout.Row=13;
speedDrop=uidropdown(controls,'Items',{'1×','2×','5×','10×'},'ItemsData',[1 2 5 10],'Value',5,'ValueChangedFcn',@onPlaybackSpeed);
speedDrop.Layout.Row=13; speedDrop.Layout.Column=2;
timeline=uislider(controls,'Limits',[0 1],'Value',0,'Enable','off','ValueChangedFcn',@onSeek);
timeline.Layout.Row=14; timeline.Layout.Column=[1 2]; timeline.MajorTicks=[0 1];
hint=uilabel(controls,'Text',sprintf('默认取货：三层货架，每层 2 箱\n默认码垛：3 列 × 1 行，共 2 层\n橙色待取 / 黄色夹持 / 绿色已码放'), ...
    'WordWrap','on','FontSize',11,'FontColor',[.34 .41 .49]); hint.Layout.Row=15; hint.Layout.Column=[1 2];
jgrid=uigridlayout(jointTab,[13 2],'RowHeight',[repmat({24,40},1,6),{50}], ...
    'ColumnWidth',{'1x',90},'Padding',[14 16 14 10],'RowSpacing',8,'BackgroundColor','w');
jointFields=gobjects(6,1); jointSliders=gobjects(6,1);
for j=1:6
    label=uilabel(jgrid,'Text',sprintf('J%d  /  角度 (°)',j),'FontWeight','bold'); label.Layout.Row=2*j-1;
    jointFields(j)=uieditfield(jgrid,'numeric','Limits',m.qlim(j,:)*180/pi,'Value',q(j)*180/pi,'ValueDisplayFormat','%.2f','ValueChangedFcn',@(src,e)onJoint(j,src.Value));
    jointFields(j).Layout.Row=2*j-1; jointFields(j).Layout.Column=2;
    jointSliders(j)=uislider(jgrid,'Limits',m.qlim(j,:)*180/pi,'Value',q(j)*180/pi,'ValueChangedFcn',@(src,e)onJoint(j,src.Value));
    jointSliders(j).Layout.Row=2*j; jointSliders(j).Layout.Column=[1 2];
    jointSliders(j).MajorTicks=[m.qlim(j,1)*180/pi,0,m.qlim(j,2)*180/pi];
end
jhint=uilabel(jgrid,'Text','手动调节会清除当前任务计划。角度受限位约束；碰撞状态在底部提示。','WordWrap','on','FontSize',11,'FontColor',[.34 .41 .49]);
jhint.Layout.Row=13; jhint.Layout.Column=[1 2];
right=uigridlayout(rootLayout,[3 1],'RowHeight',{56,'1x',174},'Padding',0,'RowSpacing',8,'BackgroundColor',bg); right.Layout.Row=2; right.Layout.Column=2;
metrics=uigridlayout(right,[1 3],'ColumnWidth',{'1x','1x',200},'Padding',[12 4 12 4],'BackgroundColor','w');
tcpLabel=uilabel(metrics,'Text','','FontSize',12,'FontWeight','bold');
rpyLabel=uilabel(metrics,'Text','','FontSize',12);
countLabel=uilabel(metrics,'Text','','FontSize',14,'FontWeight','bold','FontColor',green,'HorizontalAlignment','right');
tabs=uitabgroup(right); tabs.Layout.Row=2;
viewTab=uitab(tabs,'Title','三维仿真'); cmpTab=uitab(tabs,'Title','三种 PTP 插补'); curveTab=uitab(tabs,'Title','六关节曲线'); wsTab=uitab(tabs,'Title','工作空间');
verifyTab=uitab(tabs,'Title','工具箱对照');
verifyGrid=uigridlayout(verifyTab,[4 1],'RowHeight',{44,55,'1x',55},'Padding',[16 12 16 12]);
verifyButton=uibutton(verifyGrid,'Text','运行工具箱交叉验证','ButtonPushedFcn',@onVerify,'FontWeight','bold');
verifyLabel=uilabel(verifyGrid,'Text','验证 ABB 模型、双向逆解、jtraj、ctraj 与工作空间。','WordWrap','on');
verifyTable=uitable(verifyGrid,'ColumnName',{'验证项目','最大误差','通过阈值'},'RowName',{},'ColumnWidth',{'auto',140,140});
uilabel(verifyGrid,'Text','对照使用固定测试位姿和相同 PTP。当前任务的碰撞与限速结果，请查看规划状态。','WordWrap','on','FontColor',[.34 .41 .49]);
vgrid=uigridlayout(viewTab,[1 1],'Padding',[4 4 4 4]); sceneAx=uiaxes(vgrid);
cgrid=uigridlayout(cmpTab,[2 2],'Padding',[8 8 8 8]); cmpAxes=gobjects(4,1);
for j=1:4, cmpAxes(j)=uiaxes(cgrid); end
pallet.plotComparison(cmpAxes,pallet.comparison(m,sc));
qgrid=uigridlayout(curveTab,[3 1],'Padding',[8 4 8 4]); curveAxes=gobjects(3,1); curveLines=gobjects(6,3);
titles={'关节角 / °','角速度 / °/s','角加速度 / °/s²'};
for j=1:3
    curveAxes(j)=uiaxes(qgrid); curveLines(:,j)=plot(curveAxes(j),NaN,NaN(1,6),'LineWidth',1.1); grid(curveAxes(j),'on'); ylabel(curveAxes(j),titles{j});
end
legend(curveAxes(1),compose('J%d',1:6),'Orientation','horizontal','Location','northoutside'); xlabel(curveAxes(3),'时间 / s');
wgrid=uigridlayout(wsTab,[2 1],'RowHeight',{34,'1x'},'Padding',[10 10 10 10]);
workspaceButton=uibutton(wgrid,'Text','生成工作空间 / 12,001 个采样点','ButtonPushedFcn',@onWorkspace); wsAx=uiaxes(wgrid);
jointTable=uitable(right,'Data',zeros(6,6),'ColumnName',{'关节','角度 / °','角速度 / °/s','角加速度 / °/s²','下限 / °','上限 / °'}, ...
    'RowName',{},'ColumnWidth',{60,100,130,150,100,100}); jointTable.Layout.Row=3;
status=uilabel(rootLayout,'Text','就绪：设置参数后，点击“规划完整码垛任务”。','FontSize',12,'FontColor',ink,'WordWrap','on'); status.Layout.Row=3; status.Layout.Column=[1 2];
fontObjects=findall(fig,'-property','FontName'); set(fontObjects,'FontName','Microsoft YaHei');
player=timer('ExecutionMode','fixedSpacing','Period',.05,'Name','PalletizerAnimation','TimerFcn',@onTick);
fig.CloseRequestFcn=@onClose;
render();
app=struct('Figure',fig,'PlanButton',planButton,'PlayButton',playButton,'PauseButton',pauseButton, ...
    'ResetButton',resetButton,'ExportButton',exportButton,'JointFields',jointFields,'JointSliders',jointSliders, ...
    'ConfigFields',fields,'Timeline',timeline,'Timer',player,'State',@state,'Tabs',tabs,'SceneAxes',sceneAx,'WorkspaceButton',workspaceButton, ...
    'Backend',backendDrop,'VerifyButton',verifyButton);

    function input=field(label,value,limits,row)
        lab=uilabel(controls,'Text',label); lab.Layout.Row=row; lab.Layout.Column=1;
        input=uieditfield(controls,'numeric','Value',value,'Limits',limits,'ValueDisplayFormat','%.3g','ValueChangedFcn',@onConfig);
        input.Layout.Row=row; input.Layout.Column=2;
    end
    function result=homePose()
        pose=eye(4); pose(1:3,1:3)=sc.R; pose(1:3,4)=sc.home';
        result=pallet.ik(pose,m,m.seed);
    end
    function result=state()
        result=struct('q',q,'plan',plan,'index',index,'held',held,'placed',placed,'busy',busy,'lastError',lastError,'scene',sc, ...
            'backend',backend,'verification',verification);
    end
    function updateModeLabel()
        if strcmp(backend,'toolbox'), label='工具箱运动学'; else, label='自编解析运动学'; end
        modeLabel.Text=['ABB IRB 1600  ·  三层货架  ·  ' label];
    end
    function onBackend(~,~)
        if busy||~isgraphics(fig), return; end
        requested=backendDrop.Value; stopPlayer(); setBusy(true);
        message('正在切换计算模式…',false); drawnow;
        if ~isgraphics(fig), return; end
        try
            if strcmp(requested,'toolbox'), candidate=pallet.toolboxModel(); else, candidate=pallet.model(); end
            pose=[sc.R sc.home';0 0 0 1]; nextq=pallet.ik(pose,candidate,candidate.seed);
            clearPlan(); m=candidate; backend=requested; q=nextq; sceneHandles=[];
            updateModeLabel(); render(); lastError="";
            cla(wsAx); title(wsAx,'切换模式后，请重新生成工作空间');
            message('计算模式已切换，请重新规划任务。',false);
        catch err
            backendDrop.Value=backend; lastError=string(err.message); message("切换失败："+lastError,true);
        end
        setBusy(false);
    end
    function onVerify(~,~)
        if busy||~isgraphics(fig), return; end
        stopPlayer(); setBusy(true); message('正在校核独立 DH 模型、逆解和轨迹…',false); drawnow;
        if ~isgraphics(fig), return; end
        try
            verification=pallet.verifyToolbox();
            if ~isgraphics(fig), return; end
            verifyTable.Data=[cellstr(verification.metrics.Check), ...
                cellstr(compose('%.3e',verification.metrics.MaxError)), ...
                cellstr(compose('%.1e',verification.metrics.Tolerance))];
            verifyLabel.Text=sprintf('通过：%d 个位姿，%d 个工作空间点；正解位置最大误差 %.2e m。', ...
                verification.sampleCount,verification.workspaceSamples,verification.maxFKPositionError_m);
            lastError=""; tabs.SelectedTab=verifyTab; message('工具箱交叉验证通过。',false);
        catch err
            verification=[]; verifyTable.Data=[]; lastError=string(err.message);
            verifyLabel.Text="验证失败："+lastError; message(verifyLabel.Text,true);
        end
        setBusy(false);
    end
    function message(text,isError)
        if ~isgraphics(fig), return; end
        status.Text=char(text);
        if isError, status.FontColor=[.7 .15 .1]; else, status.FontColor=ink; end
    end
    function stopPlayer()
        if isvalid(player)&&strcmp(player.Running,'on'), stop(player); end
        if isgraphics(pauseButton), pauseButton.Enable='off'; end
    end
    function setBusy(value)
        if ~isgraphics(fig), return; end
        busy=value; if value, enabled='off'; else, enabled='on'; end
        planButton.Enable=enabled; resetButton.Enable=enabled; workspaceButton.Enable=enabled;
        backendDrop.Enable=enabled; verifyButton.Enable=enabled;
        names=fieldnames(fields); for k=1:numel(names), fields.(names{k}).Enable=enabled; end
        set(jointFields,'Enable',enabled); set(jointSliders,'Enable',enabled);
        if ~value&&~isempty(plan), mode='on'; else, mode='off'; end
        playButton.Enable=mode; exportButton.Enable=mode; timeline.Enable=mode;
    end
    function clearPlan()
        stopPlayer(); plan=[]; index=1; held=0; placed=0;
        timeline.Value=0; timeline.Limits=[0 1]; timeline.MajorTicks=[0 1];
        timeline.MajorTickLabelsMode='auto';
        playButton.Enable='off'; exportButton.Enable='off'; timeline.Enable='off';
        if ~isempty(sceneHandles)
            set(sceneHandles.trace,'XData',NaN,'YData',NaN,'ZData',NaN);
            set(sceneHandles.fullPath,'XData',NaN,'YData',NaN,'ZData',NaN);
        end
        for j=1:numel(curveLines), set(curveLines(j),'XData',NaN,'YData',NaN); end
        for j=1:numel(cmpAxes), cla(cmpAxes(j)); title(cmpAxes(j),'请重新规划以更新对比'); end
    end
    function onConfig(~,~)
        if busy, return; end
        clearPlan(); q=homePose(); render(); lastError="";
        message('参数已修改。请重新规划，三维场景将在规划成功后更新。',false);
    end
    function onJoint(j,value)
        if busy, return; end
        clearPlan(); q(j)=value*pi/180; lastError=""; render();
        hits=pallet.collisionCheck(q,m,sc,0,0);
        if isempty(hits), message('手动关节模式：当前采样位姿未检出环境碰撞。',false);
        else, message("手动位姿碰撞提示："+hits(1),true); end
    end
    function onPlan(~,~)
        if busy, return; end
        clearPlan(); setBusy(true); message('正在计算逆运动学、圆弧过渡和碰撞预检…',false); drawnow;
        if ~isgraphics(fig), return; end
        try
            cfg=pallet.defaultConfig(); cfg.count=fields.count.Value; cfg.columns=fields.columns.Value; cfg.rows=fields.rows.Value;
            cfg.box=[fields.length.Value fields.width.Value fields.height.Value]; cfg.speed=fields.speed.Value; cfg.clearance=fields.clearance.Value;
            candidateScene=pallet.scene(cfg,m); candidate=pallet.planTask(candidateScene,m,cfg);
            if ~isgraphics(fig), return; end
            sc=candidateScene; plan=candidate; index=1; held=0; placed=0; q=plan.q(1,:); sceneHandles=[]; lastError="";
            timeline.Limits=[0 plan.duration]; timeline.Value=0; timeline.MajorTicks=linspace(0,plan.duration,4);
            timeline.MajorTickLabels=cellstr(compose('%.0f s',timeline.MajorTicks));
            render(); set(sceneHandles.fullPath,'XData',plan.p(:,1),'YData',plan.p(:,2),'ZData',plan.p(:,3));
            values={plan.q,plan.qd,plan.qdd};
            for a=1:3
                for j=1:6, set(curveLines(j,a),'XData',plan.t,'YData',values{a}(:,j)*180/pi); end
                xlim(curveAxes(a),[0 plan.duration]);
            end
            pallet.plotComparison(cmpAxes,pallet.comparison(m,sc)); tabs.SelectedTab=viewTab;
            message(sprintf('规划通过 | %d 箱 | %.1f s | %d 段圆弧 | 采样碰撞预检通过',cfg.count,plan.duration,plan.arcCount),false);
        catch err
            lastError=string(err.message); plan=[]; message("规划失败："+lastError,true);
        end
        setBusy(false);
    end
    function onPlay(~,~)
        if busy||isempty(plan), return; end
        stopPlayer(); if index>=numel(plan.t), onReset([],[]); end
        baseTime=plan.t(index); clockToken=tic; pauseButton.Enable='on'; start(player);
    end
    function onPause(~,~)
        stopPlayer(); message(sprintf('已暂停 | 仿真时间 %.2f s',timeline.Value),false);
    end
    function onPlaybackSpeed(~,~)
        if strcmp(player.Running,'on'), baseTime=plan.t(index); clockToken=tic; end
    end
    function onTick(~,~)
        try
            target=baseTime+toc(clockToken)*speedDrop.Value;
            index=find(plan.t<=target,1,'last'); if isempty(index), index=1; end
            render();
            message(sprintf('%s | %.1f / %.1f s | 已码放 %d/%d',plan.phase(index),plan.t(index),plan.duration,placed,sc.cfg.count),false);
            if index==numel(plan.t), stopPlayer(); message(sprintf('任务完成：%d 个箱体已整齐码放。',sc.cfg.count),false); end
            drawnow limitrate;
        catch err
            stopPlayer(); lastError=string(err.message); message("播放停止："+lastError,true);
        end
    end
    function onSeek(~,~)
        if busy||isempty(plan), return; end
        stopPlayer(); [~,index]=min(abs(plan.t-timeline.Value)); render();
        message(sprintf('时间检查 | %s | %.2f s',plan.phase(index),plan.t(index)),false);
    end
    function onReset(~,~)
        if busy, return; end
        stopPlayer(); index=1; held=0; placed=0;
        if isempty(plan), q=homePose(); else, q=plan.q(1,:); end
        render(); message('已复位到任务起点。',false);
    end
    function render()
        if ~isgraphics(fig), return; end
        qd=zeros(1,6); qdd=qd;
        if ~isempty(plan)
            q=plan.q(index,:); qd=plan.qd(index,:); qdd=plan.qdd(index,:); held=plan.held(index); placed=plan.placed(index);
            timeline.Value=plan.t(index);
        end
        sceneHandles=pallet.drawScene(sceneAx,m,sc,q,held,placed,sceneHandles);
        if ~isempty(plan)
            set(sceneHandles.trace,'XData',plan.p(1:index,1),'YData',plan.p(1:index,2),'ZData',plan.p(1:index,3));
        end
        T=pallet.fk(q,m); R=T(1:3,1:3); p=T(1:3,4);
        rpy=pallet.rpy(R)*180/pi;
        tcpLabel.Text=sprintf('工具中心 TCP / m\nX %.3f    Y %.3f    Z %.3f',p);
        rpyLabel.Text=sprintf('姿态 RPY / °\nR %.1f    P %.1f    Y %.1f',rpy);
        countLabel.Text=sprintf('已码放  %02d / %02d\n夹持箱体  %02d',placed,sc.cfg.count,held);
        jointTable.Data=[num2cell((1:6)'),cellstr(compose('%.2f',[q' qd' qdd' m.qlim]*180/pi))];
        for j=1:6, jointFields(j).Value=q(j)*180/pi; jointSliders(j).Value=q(j)*180/pi; end
    end
    function onWorkspace(~,~)
        if busy, return; end
        stopPlayer(); setBusy(true); message('正在采样关节限位工作空间…',false); drawnow;
        if ~isgraphics(fig), return; end
        try
            ws=pallet.workspace(m,12000); scatter3(wsAx,ws.points(:,1),ws.points(:,2),ws.points(:,3),4,ws.points(:,3),'filled');
            axis(wsAx,'equal'); grid(wsAx,'on'); colormap(wsAx,turbo); view(wsAx,38,25);
            xlabel(wsAx,'X / m'); ylabel(wsAx,'Y / m'); zlabel(wsAx,'Z / m');
            title(wsAx,sprintf('最大水平半径 %.2f m / %d 个样本',ws.maxHorizontalRadius,ws.sampleCount));
            message(sprintf('工作空间已生成：ABB 标称臂展 1.45 m；含本项目偏置吸盘的采样水平半径 %.3f m。',ws.maxHorizontalRadius),false);
        catch err
            lastError=string(err.message); message(lastError,true);
        end
        setBusy(false);
    end
    function onExport(~,~)
        if busy||isempty(plan), return; end
        stopPlayer(); setBusy(true); message('正在导出 CSV、MAT 和结果图…',false); drawnow;
        if ~isgraphics(fig), return; end
        try
            if strcmp(backend,'toolbox'), outputName='toolbox'; else, outputName='simulation'; end
            folder=fullfile(root,'output',outputName); pallet.exportResults(plan,sc,m,folder);
            if strcmp(backend,'toolbox'), verification=pallet.verifyToolbox(folder); end
            if ~isgraphics(fig), return; end
            exportapp(fig,fullfile(folder,'gui_snapshot.png'));
            message("已导出到："+string(folder),false);
        catch err
            lastError=string(err.message); message("导出失败："+lastError,true);
        end
        setBusy(false);
    end
    function onClose(~,~)
        if isvalid(player), stop(player); delete(player); end
        delete(fig);
    end
end
