function app=palletizer_gui(visible,backend)
%PALLETIZER_GUI Shared scene/UI with optional course Robotics Toolbox backend.
if nargin<1, visible='on'; end
if nargin<2, backend='self'; end
root=fileparts(mfilename('fullpath')); m=pallet.model(); cfg=pallet.defaultConfig();
if strcmp(backend,'toolbox'), m=pallet.toolboxModel(); end
verification=[];
sc=pallet.scene(cfg,m); q=homePose(); plan=[]; index=1; held=0; placed=0; busy=false; lastError="";
baseTime=0; clockToken=[]; sceneHandles=[];
c=pallet.theme(); icons=fullfile(root,'assets','ui');
screen=get(groot,'ScreenSize'); wh=min([1920 1080],floor(screen(3:4)-[40 110]));
fig=uifigure('Name','PALLET / 六轴智能码垛仿真','Visible','off','Color',c.chalk, ...
    'Position',[20 62 wh],'Theme','light','AutoResizeChildren','off');
frame=gridBox(fig,{64,'1x',94},{'1x'},c.steel,0,0);
header=gridBox(frame,{'1x'},{46,306,'1x',310},c.ink,[18 6 16 6],12);
uiimage(header,'ImageSource',icon('arm'));
brand=gridBox(header,{31,17},{'1x'},c.ink,0,0);
label(brand,'智能码垛机器人仿真系统',23,c.paper,c.font,'left','bold');
label(brand,'R O B O T   P A L L E T I Z I N G   S I M U L A T O R',12,c.safety,c.display);
modelLabel=label(header,'ABB IRB 1600-10/1.45     /     六自由度     /     三层货架',16,c.chalk,c.font,'center','bold');
modeBar=gridBox(header,{'1x'},{94,'1x'},c.ink,[0 7 0 7],2);
modeNames={'自编程序','机器人工具箱 / RVC1 RTB9'};
% Retain the original programmatic mode selector as the single value source.
backendDrop=uidropdown(fig,'Visible','off','Items',modeNames,'ItemsData',{'self','toolbox'}, ...
    'Value',backend,'ValueChangedFcn',@onBackend);
modeButtons=gobjects(1,2);
for iRow=1:2
    modeButtons(iRow)=button(modeBar,modeNames{iRow},@(~,~)selectMode(iRow),c.slate,c.paper);
end
updateModeLabel();

body=gridBox(frame,{'1x'},{310,'1x',330},c.steel,[12 12 12 12],12);
left=gridBox(body,{42,'1x',56},{'1x'},c.rail,0,0);
selectors=gridBox(left,{'1x'},{'1x','1x'},c.rail,0,1);
controlButtons(1)=button(selectors,'码垛任务',@(~,~)controlPage(1),c.blue,c.paper);
controlButtons(2)=button(selectors,'手动关节',@(~,~)controlPage(2),c.steel,c.ink);
controlButtons(2).Tag='jointControl';
controls=gridBox(left,{36,22,'1x','1x','1x',22,'1x','1x','1x',22,'1x','1x',42}, ...
    {'1x','1x',32},c.rail,[16 12 12 10],8);
span(section(controls,'01','码垛任务设置','TASK CONFIG',c.rail),1,[1 3]);
group('箱体排列',2); group('箱体尺寸',6); group('运动参数',10);
fields.count=field('箱体数量',cfg.count,[6 12],3,'箱');
fields.columns=field('每层列数',cfg.columns,[1 4],4,'列');
fields.rows=field('每层行数',cfg.rows,[1 3],5,'行');
fields.length=field('箱体长度',cfg.box(1),[.06 .18],7,'m');
fields.width=field('箱体宽度',cfg.box(2),[.06 .16],8,'m');
fields.height=field('箱体高度',cfg.box(3),[.05 .16],9,'m');
fields.speed=field('搬运速度',cfg.speed,[.05 .50],11,'m/s');
fields.clearance=field('安全抬升高度',cfg.clearance,[.15 .30],12,'m');
hint=uiimage(controls,'ImageSource',icon('courtyard'),'ScaleMethod','stretch');
span(hint,13,[1 3]);
jgrid=gridBox(left,[{36},repmat({'1x','1x'},1,6),{42}],{26,'1x',80},c.rail,[16 12 16 10],5);
span(jgrid,2,1); jgrid.Visible='off';
span(section(jgrid,'02','手动关节控制','JOINT CONTROL',c.rail),1,[1 3]);
jointFields=gobjects(6,1); jointSliders=gobjects(6,1);
for iRow=1:6
    lim=m.qlim(iRow,:)*180/pi;
    span(label(jgrid,sprintf('J%d',iRow),16,c.ink,c.mono,'left','bold'),2*iRow,1);
    span(label(jgrid,sprintf('%d° ~ %d°',round(lim)),13,c.muted,c.mono),2*iRow,2);
    jointFields(iRow)=uieditfield(jgrid,'numeric','Limits',lim,'Value',q(iRow)*180/pi, ...
        'ValueDisplayFormat','%.2f°','ValueChangedFcn',@(src,~)onJoint(iRow,src.Value), ...
        'FontName',c.mono,'FontSize',15,'BackgroundColor',c.paper,'FontColor',c.ink);
    span(jointFields(iRow),2*iRow,3);
    jointSliders(iRow)=uislider(jgrid,'Limits',lim,'Value',q(iRow)*180/pi,'MajorTicks',[],'MinorTicks',[], ...
        'ValueChangedFcn',@(src,~)onJoint(iRow,src.Value),'ValueChangingFcn',@(~,e)onJoint(iRow,e.Value));
    span(jointSliders(iRow),2*iRow+1,[1 3]);
end
warningLabel=label(jgrid,'手动调节会清除当前规划。碰撞检查结果见底部。',12,c.muted,c.font);
warningLabel.WordWrap='on'; span(warningLabel,14,[1 3]);
action=gridBox(left,{'1x'},{'1x'},c.rail,[12 12 12 0],0); span(action,3,1);
planButton=button(action,'规划完整码垛任务',@onPlan,c.blue,c.paper,'plan');
planButton.FontSize=16;

% The native tab group still owns the pages and their selection state.
center=gridBox(body,{18,24,'1x'},{'1x'},c.paper,0,0);
% The selector covers the native tab strip. The remaining area resizes with the grid.
tabs=uitabgroup(center,'SelectionChangedFcn',@(~,~)highlightPage());
span(tabs,[2 3],1);
nav=gridBox(center,{'1x',3},{'1x','1.25x','1.1x','1x','1.1x'},c.chalk,0,0);
span(nav,[1 2],1);
pageNames={'三维仿真','三种 PTP 插补','六关节曲线','工作空间','工具箱对照'};
pages=gobjects(1,5); pageButtons=gobjects(1,5); underlines=gobjects(1,5);
for iRow=1:5
    pages(iRow)=uitab(tabs,'Title',pageNames{iRow},'BackgroundColor',c.paper);
    pageButtons(iRow)=button(nav,pageNames{iRow},@(~,~)showPage(iRow),c.chalk,c.ink);
    pageButtons(iRow).Tag='viewSelector'; span(pageButtons(iRow),1,iRow);
    underlines(iRow)=uilabel(nav,'Text','','BackgroundColor',c.line); span(underlines(iRow),2,iRow);
end
backdrop=[];
showPage(1);
vgrid=gridBox(pages(1),{'1x',34},{'1x'},c.paper,[8 4 8 6],0);
sceneAx=uiaxes(vgrid);
key=gridBox(vgrid,{'1x'},{'1x',12,50,12,50,12,64,26,70,'1x'},c.chalk,[8 0 8 0],6);
swatches=[.78 .54 .29;1 .68 .12;.12 .55 .47];
keyNames={'待取','夹持','已码放'};
for iRow=1:3
    span(label(key,'■',16,swatches(iRow,:),c.font),1,2*iRow);
    span(label(key,keyNames{iRow},13,c.ink,c.font),1,2*iRow+1);
end
span(label(key,'━━',14,c.trace,c.font),1,8); span(label(key,'末端轨迹',13,c.ink,c.font),1,9);
backdrop=pallet.panorama(vgrid,root);
cgrid=gridBox(pages(2),{'1x','1x'},{'1x','1x'},c.paper,8,8); cmpAxes=gobjects(4,1);
for iRow=1:4, cmpAxes(iRow)=uiaxes(cgrid); end
pallet.plotComparison(cmpAxes,pallet.comparison(m,sc));
qgrid=gridBox(pages(3),{'1x','1x','1x'},{'1x'},c.paper,8,4);
curveAxes=gobjects(3,1); curveLines=gobjects(6,3);
titles={'关节角 / °','角速度 / °/s','角加速度 / °/s²'};
for iRow=1:3
    curveAxes(iRow)=uiaxes(qgrid);
    curveLines(:,iRow)=plot(curveAxes(iRow),[NaN;NaN],NaN(2,6));
    pallet.styleJoints(curveLines(:,iRow),2);
    grid(curveAxes(iRow),'on'); ylabel(curveAxes(iRow),titles{iRow});
end
legend(curveAxes(1),compose('J%d',1:6),'Orientation','horizontal','Location','northoutside');
xlabel(curveAxes(3),'时间 / s'); pallet.styleAxes(curveAxes);
wgrid=gridBox(pages(4),{36,'1x'},{'1x'},c.paper,12,8);
workspaceButton=button(wgrid,'生成工作空间 / 12,001 个采样点',@onWorkspace,c.blue,c.paper);
wsAx=uiaxes(wgrid); pallet.styleAxes(wsAx);
verifyGrid=gridBox(pages(5),{38,46,'1x',46},{'1x'},c.paper,16,8);
verifyButton=button(verifyGrid,'运行工具箱交叉验证',@onVerify,c.blue,c.paper);
verifyLabel=label(verifyGrid,'验证 ABB 模型、双向逆解、jtraj、ctraj 与工作空间。',14,c.ink,c.font);
verifyLabel.WordWrap='on';
verifyTable=uitable(verifyGrid,'ColumnName',{'验证项目','最大误差','通过阈值'},'RowName',{}, ...
    'ColumnWidth',{'1x',130,130},'FontName',c.mono,'FontSize',14,'ForegroundColor',c.ink,'BackgroundColor',[c.paper;c.chalk]);
verifyNote=label(verifyGrid,'对照使用固定测试位姿和相同 PTP。当前任务的碰撞与限速结果见规划状态。',13,c.muted,c.font);
verifyNote.WordWrap='on';

% Keep the six rows visible without table scrollbars at laptop resolutions.
right=gridBox(body,{32,'1x',32,'1x',32,'3.8x',32,'1.5x'},{'1x'},c.chalk,[12 10 12 10],6);
section(right,'03','末端位置','TCP POSITION',c.chalk);
tcpLabels=valuesRow({'X   /   m','Y   /   m','Z   /   m'});
section(right,'04','末端姿态','ORIENTATION',c.chalk);
rpyLabels=valuesRow({'ROLL   /   °','PITCH   /   °','YAW   /   °'});
section(right,'05','关节状态','JOINT STATE',c.chalk);
jointGrid=gridBox(right,[{26},repmat({'1x'},1,6)],{26,'1x','1x','1x',78},c.chalk,0,0);
cols={'轴','角度 °','°/s','°/s²','限位 °'};
for iRow=1:5
    col=label(jointGrid,cols{iRow},12,c.paper,c.font,'center','bold'); col.BackgroundColor=c.ink;
end
jointData=gobjects(6,3);
for iRow=1:6
    rowColor=c.paper; if mod(iRow,2)==0, rowColor=c.chalk; end
    id=label(jointGrid,sprintf('J%d',iRow),14,c.blue,c.mono,'center','bold'); id.BackgroundColor=rowColor;
    for iCol=1:3
        jointData(iRow,iCol)=label(jointGrid,'',14,c.ink,c.mono,'center');
        jointData(iRow,iCol).BackgroundColor=rowColor;
    end
    bounds=label(jointGrid,sprintf('%d~%d',round(m.qlim(iRow,:)*180/pi)),13,c.muted,c.mono,'center');
    bounds.BackgroundColor=rowColor;
end
section(right,'06','任务状态','TASK STATUS',c.chalk);
task=gridBox(right,{'1x',24},{'1x','1x'},c.chalk,0,2);
countLabel=label(task,'',26,c.blue,c.mono,'left','bold');
heldLabel=label(task,'',14,c.ink,c.font,'right','bold');
label(task,'已码放 / 总数',12,c.muted,c.font);
phaseLabel=label(task,'',13,c.ink,c.font,'right');

foot=gridBox(frame,{'1x',32},{'1x'},c.ink,0,0);
transport=gridBox(foot,{'1x'},{84,84,84,48,72,'1x',174,166},c.ink,[16 12 16 12],10);
playButton=button(transport,'播放',@onPlay,c.blue,c.paper,'play');
pauseButton=button(transport,'暂停',@onPause,c.chalk,c.ink,'pause');
resetButton=button(transport,'复位',@onReset,c.chalk,c.ink,'reset');
label(transport,'倍率',13,c.paper,c.font,'right');
speedDrop=uidropdown(transport,'Items',{'1×','2×','5×','10×'},'ItemsData',[1 2 5 10], ...
    'Value',5,'ValueChangedFcn',@onPlaybackSpeed,'FontName',c.mono,'FontSize',16,'BackgroundColor',c.chalk,'FontColor',c.ink);
track=gridBox(transport,{'1x',3},{'1x'},c.ink,[12 0 12 0],0);
timeline=uislider(track,'Limits',[0 1],'Value',0,'Enable','off','ValueChangedFcn',@onSeek, ...
    'MajorTicks',[],'MinorTicks',[],'FontColor',c.chalk);
progress=gridBox(track,{3},{0,'1x'},c.slate,0,0);
uilabel(progress,'Text','','BackgroundColor',c.track);
timeLabel=label(transport,'',16,c.paper,c.mono,'center','bold');
exportButton=button(transport,'导出数据与图片',@onExport,c.slate,c.paper,'export');
set([playButton pauseButton exportButton],'Enable','off');
strip=gridBox(foot,{'1x'},{18,'1x'},c.chalk,[16 2 16 2],8);
statusIcon=uiimage(strip,'ImageSource',icon('info'));
status=label(strip,'就绪   /   设置任务参数后，点击“规划完整码垛任务”。',13,c.ink,c.font);
fig.SizeChangedFcn=@fitWindow; fitWindow();
player=timer('ExecutionMode','fixedSpacing','Period',.05,'Name','PalletizerAnimation','TimerFcn',@onTick);
fig.CloseRequestFcn=@onClose;
render(); fig.Visible=visible;
app=struct('Figure',fig,'PlanButton',planButton,'PlayButton',playButton,'PauseButton',pauseButton, ...
    'ResetButton',resetButton,'ExportButton',exportButton,'JointFields',jointFields,'JointSliders',jointSliders, ...
    'ConfigFields',fields,'Timeline',timeline,'Timer',player,'State',@state,'Tabs',tabs,'SceneAxes',sceneAx,'WorkspaceButton',workspaceButton, ...
    'Backend',backendDrop,'VerifyButton',verifyButton);


    function path=icon(name)
        path=fullfile(icons,[name '.svg']);
    end
    function b=button(parent,str,callback,bg,fg,symbol)
        b=uibutton(parent,'Text',str,'ButtonPushedFcn',callback,'BackgroundColor',bg, ...
            'FontColor',fg,'FontName',c.font,'FontSize',14,'FontWeight','bold');
        if nargin>5, b.Icon=icon(symbol); end
    end
    function bar=section(parent,num,str,en,bg)
        bar=gridBox(parent,{'1x',1},{26,'1x','fit'},bg,0,4);
        tag=label(bar,num,15,c.ink,c.mono,'center','bold');
        tag.BackgroundColor=c.safety;
        label(bar,[' ' str],16,c.ink,c.font,'left','bold');
        label(bar,en,12,c.muted,c.display,'right');
        span(uilabel(bar,'Text','','BackgroundColor',c.muted),2,[1 3]);
    end
    function group(str,r)
        span(label(controls,str,13,c.blue*.9,c.font,'left','bold'),r,[1 3]);
    end
    function input=field(str,value,limits,r,unit)
        span(label(controls,str,14,c.ink,c.font),r,1);
        input=uieditfield(controls,'numeric','Value',value,'Limits',limits,'ValueDisplayFormat','%.3g', ...
            'ValueChangedFcn',@onConfig,'FontName',c.mono,'FontSize',16,'FontColor',c.ink, ...
            'BackgroundColor',c.paper,'HorizontalAlignment','right');
        span(input,r,2); span(label(controls,unit,13,c.muted,c.font),r,3);
    end
    function items=valuesRow(keys)
        row=gridBox(right,{18,'1x'},{'1x','1x','1x'},c.chalk,0,0);
        for n=1:3, label(row,keys{n},12,c.muted,c.display,'center'); end
        items=gobjects(1,3);
        for n=1:3, items(n)=label(row,'',22,c.ink,c.mono,'center','bold'); end
    end
    function fitWindow(~,~)
        w=fig.Position(3); ht=fig.Position(4);
        side=max(256,round(.19*w)); dataWidth=max(284,round(.195*w));
        if w<1500
            body.ColumnWidth={side,'1x',dataWidth};
        else
            body.ColumnWidth={'19x','61.5x','19.5x'};
        end
        small=ht<800;
        if small
            frame.RowHeight={56,'1x',82}; foot.RowHeight={'1x',28};
            transport.Padding=[12 9 12 9]; body.Padding=8; body.ColumnSpacing=8;
            controls.RowSpacing=4; controls.Padding=[12 8 8 6]; jgrid.RowSpacing=2;
            left.RowHeight={36,'1x',50}; center.RowHeight={12,24,'1x'};
            right.RowSpacing=3; right.Padding=[8 6 8 6];
            right.RowHeight={28,'1x',28,'1x',28,'3.9x',28,'1.45x'};
        else
            frame.RowHeight={64,'1x',94}; foot.RowHeight={'1x',32};
            transport.Padding=[16 12 16 12]; body.Padding=12; body.ColumnSpacing=12;
            controls.RowSpacing=8; controls.Padding=[16 12 12 10]; jgrid.RowSpacing=5;
            left.RowHeight={42,'1x',60}; center.RowHeight={18,24,'1x'};
            right.RowSpacing=6; right.Padding=[12 10 12 10];
            right.RowHeight={32,'1x',32,'1x',32,'3.8x',32,'1.5x'};
        end
        rows=controls.RowHeight;
        rows{13}=max(44,min(round((side-28)*.29),ht-644));
        controls.RowHeight=rows;
        set([tcpLabels rpyLabels],'FontSize',min(26,floor((dataWidth-24)/12)));
        set(jointData,'FontSize',min(16,floor((dataWidth-132)/12)));
        if w<1240
            modelLabel.Text='ABB IRB 1600-10/1.45   /   6 轴   /   3 层';
            modelLabel.FontSize=14;
        else
            modelLabel.Text='ABB IRB 1600-10/1.45     /     六自由度     /     三层货架';
            modelLabel.FontSize=16;
        end
    end
    function showPage(n)
        tabs.SelectedTab=pages(n); highlightPage();
    end
    function highlightPage()
        n=find(tabs.SelectedTab==pages);
        if ~isempty(backdrop) && isgraphics(backdrop) && isequal(backdrop.Data,'ready')
            sendEventToHTMLSource(backdrop,'active',n==1);
        end
        set(pageButtons,'BackgroundColor',c.chalk,'FontColor',c.ink);
        set(underlines,'BackgroundColor',c.line);
        pageButtons(n).BackgroundColor=c.blue; pageButtons(n).FontColor=c.paper;
        underlines(n).BackgroundColor=c.safety;
    end
    function controlPage(n)
        controls.Visible=(n==1); jgrid.Visible=(n==2);
        set(controlButtons,'BackgroundColor',c.steel,'FontColor',c.ink);
        controlButtons(n).BackgroundColor=c.blue; controlButtons(n).FontColor=c.paper;
    end
    function selectMode(n)
        if busy||strcmp(backend,backendDrop.ItemsData{n}), return; end
        backendDrop.Value=backendDrop.ItemsData{n}; onBackend([],[]);
    end
    function updateModeLabel()
        set(modeButtons,'BackgroundColor',c.slate,'Icon','');
        active=modeButtons(strcmp(backend,backendDrop.ItemsData));
        active.BackgroundColor=c.blue;
        active.Icon=icon('selected');
    end
    function result=homePose()
        pose=eye(4); pose(1:3,1:3)=sc.R; pose(1:3,4)=sc.home';
        result=pallet.ik(pose,m,m.seed);
    end
    function result=state()
        result=struct('q',q,'plan',plan,'index',index,'held',held,'placed',placed,'busy',busy,'lastError',lastError,'scene',sc, ...
            'backend',backend,'verification',verification);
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
            lastError=""; showPage(5); message('工具箱交叉验证通过。',false);
        catch err
            verification=[]; verifyTable.Data=[]; lastError=string(err.message);
            verifyLabel.Text="验证失败："+lastError; message(verifyLabel.Text,true);
        end
        setBusy(false);
    end
    function message(text,isError)
        if ~isgraphics(fig), return; end
        status.Text=char(text); status.Tooltip=char(text);
        if isError
            status.FontColor=c.brick; statusIcon.ImageSource=icon('alert');
        elseif ~isequal(status.FontColor,c.ink)
            status.FontColor=c.ink; statusIcon.ImageSource=icon('info');
        end
    end
    function stopPlayer()
        if isvalid(player)&&strcmp(player.Running,'on'), stop(player); end
        if isgraphics(pauseButton), pauseButton.Enable='off'; end
    end
    function setBusy(value)
        if ~isgraphics(fig), return; end
        busy=value; if value, enabled='off'; else, enabled='on'; end
        planButton.Enable=enabled; resetButton.Enable=enabled; workspaceButton.Enable=enabled;
        set(modeButtons,'Enable',enabled); speedDrop.Enable=enabled;
        backendDrop.Enable=enabled; verifyButton.Enable=enabled;
        names=fieldnames(fields); for k=1:numel(names), fields.(names{k}).Enable=enabled; end
        set(jointFields,'Enable',enabled); set(jointSliders,'Enable',enabled);
        if ~value&&~isempty(plan), mode='on'; else, mode='off'; end
        playButton.Enable=mode; exportButton.Enable=mode; timeline.Enable=mode;
    end
    function clearPlan()
        stopPlayer(); plan=[]; index=1; held=0; placed=0;
        timeline.Value=0; timeline.Limits=[0 1]; timeline.MajorTicks=[]; updateTime(0,0);
        playButton.Enable='off'; exportButton.Enable='off'; timeline.Enable='off';
        if ~isempty(sceneHandles)
            set(sceneHandles.trace,'XData',NaN,'YData',NaN,'ZData',NaN);
            set(sceneHandles.fullPath,'XData',NaN,'YData',NaN,'ZData',NaN);
        end
        set(curveLines,'MarkerIndices',1,'XData',NaN,'YData',NaN);
        for j=1:numel(cmpAxes), cla(cmpAxes(j)); title(cmpAxes(j),'请重新规划以更新对比'); end
    end
    function onConfig(~,~)
        if busy, return; end
        clearPlan(); q=homePose(); render(); lastError="";
        message('参数已修改。请重新规划，三维场景将在规划成功后更新。',false);
    end
    function onJoint(j,value)
        if busy, return; end
        if ~isempty(plan)||~isempty(cmpAxes(1).Children), clearPlan(); end
        q(j)=value*pi/180; lastError=""; render(); phaseLabel.Text='手动关节';
        hits=pallet.collisionCheck(q,m,sc,0,0);
        if isempty(hits), message('手动关节模式：当前采样位姿未检出环境碰撞。',false);
        else, message("手动位姿碰撞提示："+hits(1),true); end
    end
    function onPlan(~,~)
        if busy, return; end
        clearPlan(); render(); setBusy(true); planButton.Text='正在规划…'; message('正在计算逆运动学、圆弧过渡和碰撞预检…',false); drawnow;
        if ~isgraphics(fig), return; end
        try
            cfg=pallet.defaultConfig(); cfg.count=fields.count.Value; cfg.columns=fields.columns.Value; cfg.rows=fields.rows.Value;
            cfg.box=[fields.length.Value fields.width.Value fields.height.Value]; cfg.speed=fields.speed.Value; cfg.clearance=fields.clearance.Value;
            candidateScene=pallet.scene(cfg,m); candidate=pallet.planTask(candidateScene,m,cfg);
            if ~isgraphics(fig), return; end
            sc=candidateScene; plan=candidate; index=1; held=0; placed=0; q=plan.q(1,:); sceneHandles=[]; lastError="";
            timeline.Limits=[0 plan.duration]; timeline.Value=0; timeline.MajorTicks=linspace(0,plan.duration,9);
            timeline.MajorTickLabels=repmat({''},1,9); timeline.MinorTicks=[];
            render(); set(sceneHandles.fullPath,'XData',plan.p(:,1),'YData',plan.p(:,2),'ZData',plan.p(:,3));
            values={plan.q,plan.qd,plan.qdd};
            for a=1:3
                for j=1:6, set(curveLines(j,a),'XData',plan.t,'YData',values{a}(:,j)*180/pi); end
                pallet.styleJoints(curveLines(:,a),numel(plan.t));
                xlim(curveAxes(a),[0 plan.duration]);
            end
            pallet.plotComparison(cmpAxes,pallet.comparison(m,sc)); showPage(1);
            message(sprintf('规划通过 | %d 箱 | %.1f s | %d 段圆弧 | 采样碰撞预检通过',cfg.count,plan.duration,plan.arcCount),false);
        catch err
            lastError=string(err.message); plan=[]; message("规划失败："+lastError,true);
        end
        if isgraphics(planButton), planButton.Text='规划完整码垛任务'; end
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
    function updateTime(nowSec,total)
        timeLabel.Text=sprintf('%.2f / %.2f s',nowSec,total);
        fraction=nowSec/max(eps,total);
        if fraction==0
            progress.ColumnWidth={0,'1x'};
        elseif fraction==1
            progress.ColumnWidth={'1x',0};
        else
            progress.ColumnWidth={sprintf('%.6fx',fraction),sprintf('%.6fx',1-fraction)};
        end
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
        rpy=pallet.rpy(R)*180/pi; rpy(abs(rpy)<.05)=0;
        for k=1:3
            tcpLabels(k).Text=sprintf('%.3f',p(k));
            rpyLabels(k).Text=sprintf('%.1f',rpy(k)+0.0);
        end
        countLabel.Text=sprintf('%02d / %02d',placed,sc.cfg.count);
        if held
            heldLabel.Text=sprintf('夹持   %02d',held); heldLabel.FontColor=c.ochre*.9;
        else
            heldLabel.Text='未夹持'; heldLabel.FontColor=c.muted;
        end
        if isempty(plan)
            phaseLabel.Text='待规划'; updateTime(0,0);
        else
            phaseLabel.Text=plan.phase(index);
            if index==numel(plan.t), phaseLabel.Text='码垛完成'; end
            updateTime(plan.t(index),plan.duration);
        end
        vals=[q' qd' qdd']*180/pi;
        vals(abs(vals)<.005)=0;
        for k=1:numel(vals)
            jointData(k).Text=sprintf('%.2f',vals(k));
        end
        for j=1:6, jointFields(j).Value=q(j)*180/pi; jointSliders(j).Value=q(j)*180/pi; end
    end
    function onWorkspace(~,~)
        if busy, return; end
        stopPlayer(); setBusy(true); message('正在采样关节限位工作空间…',false); drawnow;
        if ~isgraphics(fig), return; end
        try
            ws=pallet.workspace(m,12000); scatter3(wsAx,ws.points(:,1),ws.points(:,2),ws.points(:,3),4,ws.points(:,3),'filled');
            axis(wsAx,'equal'); grid(wsAx,'on'); colormap(wsAx,c.heightMap); pallet.styleAxes(wsAx); view(wsAx,38,25);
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
            message("已导出到："+string(folder),false);
            exportapp(fig,fullfile(folder,'gui_snapshot.png'));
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


function g=gridBox(parent,rows,cols,bg,pad,gap)
g=uigridlayout(parent,[numel(rows) numel(cols)],'RowHeight',rows,'ColumnWidth',cols, ...
    'Padding',pad,'ColumnSpacing',gap,'RowSpacing',gap,'BackgroundColor',bg);
end

function span(obj,row,column)
obj.Layout.Row=row; obj.Layout.Column=column;
end

function obj=label(parent,str,sz,color,font,align,weight)
if nargin<6, align='left'; end
if nargin<7, weight='normal'; end
obj=uilabel(parent,'Text',str,'FontSize',sz,'FontColor',color,'FontName',font, ...
    'HorizontalAlignment',align,'FontWeight',weight);
end
