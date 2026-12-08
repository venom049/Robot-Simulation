function q=toolboxIK(T,m,seed)
%TOOLBOXIK Bundled RTB9 numerical inverse, with residual and qlim checks.
if norm(T(1:3,4))>m.baseHeight+m.shoulderOffset+m.upperArm+m.forearm+ ...
        m.flangeOffset+norm(m.toolTransform(1:3,4))+1e-9
    error('pallet:Unreachable','目标超出机械臂最大几何伸展范围。');
end
% Fixed alternative starts are not analytic solutions to the requested pose.
yaw=atan2(T(2,4),T(1,4));
starts=[seed; yaw -.3 .7 0 -.4 0; yaw .6 .3 0 -.9 0; yaw .6 -1.4 0 .8 0];
warningState=warning('off','RTB:ikine:diverged'); clean=onCleanup(@()warning(warningState)); %#ok<NASGU>
foundPose=false;
for attempt=1:size(starts,1)
    % Exact RTB9 distribution file ikine.m-new, isolated under a package name.
    q=rtb9.ikine(m.robot,T,starts(attempt,:),'pinv','novarstep','tol',1e-10,'ilimit',150,'alpha',.5);
    if numel(q)~=6 || any(~isfinite(q)) || norm(m.robot.fkine(q)-T,'fro')>1e-7, continue; end
    foundPose=true; valid=true;
    % RTB does not enforce joint limits or preserve turn counts.
    for j=1:6
        turns=ceil((m.qlim(j,1)-q(j)-1e-10)/(2*pi)):floor((m.qlim(j,2)-q(j)+1e-10)/(2*pi));
        if isempty(turns), valid=false; break; end
        candidates=q(j)+2*pi*turns; [~,ix]=min(abs(candidates-seed(j))); q(j)=candidates(ix);
    end
    if valid, return; end
end
if foundPose, error('pallet:JointLimits','工具箱逆解候选均超出关节限位。'); end
error('pallet:ToolboxIK','工具箱逆解未收敛；请调整目标或初始姿态。');
end
