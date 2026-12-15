function report=verifyToolbox(folder)
%VERIFYTOOLBOX Bidirectional independent kinematics and trajectory checks.
if nargin<1, folder=''; end
environment=setup_robotics_toolbox; m=pallet.model(); tb=pallet.toolboxModel();
old=rng; cleanup=onCleanup(@()rng(old)); %#ok<NASGU>
rng(81); n=100;
q=m.qlim(:,1)'+(.15+.7*rand(n,6)).*diff(m.qlim,1,2)';
q=[zeros(1,6);m.reachPose;q]; n=size(q,1); errors=zeros(n,5);
for k=1:n
    T=pallet.fk(q(k,:),m); U=tb.robot.fkine(q(k,:));
    errors(k,1)=norm(T(1:3,4)-U(1:3,4));
    errors(k,2)=norm(T(1:3,1:3)-U(1:3,1:3),'fro');
    errors(k,3)=norm(pallet.jacobian(q(k,:),m)-tb.robot.jacob0(q(k,:)),'fro');
    % A perturbed seed is deliberately not the exact target joint solution.
    seed=q(k,:)+[.02 -.025 .018 .02 -.015 .01];
    qi=pallet.ik(T,tb,seed); qa=pallet.ik(U,m,seed);
    errors(k,4)=norm(pallet.fk(qi,m)-T,'fro');
    errors(k,5)=norm(tb.robot.fkine(qa)-U,'fro');
end
sc=pallet.scene(pallet.defaultConfig(),m);
T0=[sc.R sc.home';0 0 0 1]; T1=[sc.R sc.sourceApproach(1,:)';0 0 0 1];
q0=pallet.ik(T0,m,m.seed); q1=pallet.ik(T1,m,q0);
self=pallet.jointTrajectory(q0,q1,4,.01,'quintic',m);
toolbox=pallet.jointTrajectory(q0,q1,4,.01,'quintic',tb);
jointErrors=[max(abs(self.q-toolbox.q),[],'all'),max(abs(self.qd-toolbox.qd),[],'all'), ...
    max(abs(self.qdd-toolbox.qdd),[],'all')];
[s,~,~]=pallet.timeLaw(self.t,4,'scurve');
poses=ctraj(T0,T1,s); line=squeeze(poses(1:3,4,:))';
path=pallet.roundedPath([sc.home;sc.sourceApproach(1,:)],0);
expected=pallet.evalPath(path,path.length*s);
lineError=max(vecnorm(line-expected,2,2));
ws=pallet.workspace(m,12000); wt=pallet.workspace(tb,12000);
workspaceError=max(vecnorm(ws.points-wt.points,2,2));
report=struct('environment',environment,'sampleCount',n,'workspaceSamples',wt.sampleCount, ...
    'maxFKPositionError_m',max(errors(:,1)),'maxFKRotationFrobenius',max(errors(:,2)), ...
    'maxJacobianFrobenius',max(errors(:,3)),'maxToolboxIKPoseResidual',max(errors(:,4)), ...
    'maxAnalyticIKThroughToolboxResidual',max(errors(:,5)), ...
    'jtrajMaxQError_rad',jointErrors(1),'jtrajMaxQdError_rad_s',jointErrors(2), ...
    'jtrajMaxQddError_rad_s2',jointErrors(3),'ctrajMaxPositionError_m',lineError, ...
    'workspaceMaxPositionError_m',workspaceError,'horizontalReach_m',wt.maxHorizontalRadius, ...
    'inverseSolver','RTB9 bundled ikine.m-new (unchanged), pinv, perturbed seed', ...
    'passed',all(max(errors)<[1e-10 1e-10 1e-10 1e-7 1e-7]) && ...
    all(jointErrors<1e-10)&&lineError<1e-10&&workspaceError<1e-10);
report.metrics=table(["正解位置 / m";"正解旋转矩阵";"雅可比矩阵";"工具箱逆解闭环";"自编解析解经工具箱验证"; ...
    "jtraj 角度 / rad";"jtraj 速度 / rad/s";"jtraj 加速度 / rad/s²";"ctraj 直线 / m";"工作空间 / m"], ...
    [max(errors)';jointErrors';lineError;workspaceError], ...
    [1e-10;1e-10;1e-10;1e-7;1e-7;1e-10;1e-10;1e-10;1e-10;1e-10], ...
    'VariableNames',{'Check','MaxError','Tolerance'});
if ~report.passed, error('pallet:VerificationFailed','工具箱交叉验证未通过，请查看误差。'); end
if isempty(folder), return; end
if ~isfolder(folder), mkdir(folder); end
writetable(report.metrics,fullfile(folder,'toolbox_metrics.csv'),'Encoding','UTF-8');
writetable(array2table([q errors],'VariableNames',cellstr([compose('q%d_rad',1:6), ...
    "fk_position_m","fk_rotation_fro","jacobian_fro","toolbox_ik_residual","analytic_ik_residual"])), ...
    fullfile(folder,'kinematics_validation.csv'));
writetable(array2table([wt.q wt.points],'VariableNames',cellstr([compose('q%d_rad',1:6),"x_m","y_m","z_m"])), ...
    fullfile(folder,'toolbox_workspace.csv'));
writetable(array2table([self.t line expected],'VariableNames',{'time_s','rtb_x','rtb_y','rtb_z','self_x','self_y','self_z'}), ...
    fullfile(folder,'ctraj_validation.csv'));
save(fullfile(folder,'toolbox_validation.mat'),'report','q','errors','self','toolbox');
json=rmfield(report,'metrics'); fid=fopen(fullfile(folder,'toolbox_validation.json'),'w','n','UTF-8');
fileCleanup=onCleanup(@()fclose(fid)); fprintf(fid,'%s',jsonencode(json,'PrettyPrint',true)); %#ok<NASGU>
c=pallet.theme();
f=figure('Visible','off','Color',c.paper,'Position',[40 40 1100 760]); figCleanup=onCleanup(@()close(f)); %#ok<NASGU>
tl=tiledlayout(f,2,2,'Padding','compact');
ax=nexttile(tl); semilogy(ax,max(errors(:,1:3),eps),'LineWidth',1); grid(ax,'on');
title(ax,'独立模型：正运动学与雅可比'); xlabel(ax,'测试位姿'); ylabel(ax,'误差范数'); legend(ax,{'位置','旋转矩阵','雅可比'});
ax=nexttile(tl); semilogy(ax,max(errors(:,4:5),eps),'LineWidth',1); grid(ax,'on');
title(ax,'双向逆解闭环'); xlabel(ax,'测试位姿'); ylabel(ax,'位姿矩阵残差'); legend(ax,{'工具箱逆解 → 自编正解','自编解析解 → 工具箱正解'});
ax=nexttile(tl); plot3(ax,self.p(:,1),self.p(:,2),self.p(:,3),'LineWidth',2); hold(ax,'on');
plot3(ax,toolbox.p(1:20:end,1),toolbox.p(1:20:end,2),toolbox.p(1:20:end,3),'o'); grid(ax,'on'); axis(ax,'equal');
title(ax,'五次 PTP / 自编与 jtraj'); xlabel(ax,'X / m'); ylabel(ax,'Y / m'); zlabel(ax,'Z / m'); legend(ax,{'自编','工具箱'});
ax=nexttile(tl); plot(ax,self.t,vecnorm(self.v,2,2),'LineWidth',2); hold(ax,'on');
plot(ax,toolbox.t(1:20:end),vecnorm(toolbox.v(1:20:end,:),2,2),'o'); grid(ax,'on');
title(ax,'相同 PTP 的末端速度'); xlabel(ax,'时间 / s'); ylabel(ax,'速度 / m/s'); legend(ax,{'自编','工具箱'});
set(findall(f,'-property','FontName'),'FontName','Microsoft YaHei');
pallet.styleAxes(findall(f,'Type','axes'));
exportgraphics(f,fullfile(folder,'toolbox_validation.png'),'Resolution',150,'BackgroundColor',c.paper);
end
