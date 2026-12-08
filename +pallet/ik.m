function [q,solutions] = ik(T,m,seed)
%IK ABB offset shoulder + planar arm + XYX spherical wrist, closed form.
if nargin<3, seed=zeros(1,6); end
if ~isequal(size(T),[4 4])||~isreal(T)||any(~isfinite(T),'all')|| ...
        norm(T(4,:)-[0 0 0 1])>1e-8|| ...
        norm(T(1:3,1:3)'*T(1:3,1:3)-eye(3),'fro')>1e-7||abs(det(T(1:3,1:3))-1)>1e-7
    error('pallet:InvalidPose','目标必须是有效的 4×4 齐次位姿矩阵。');
end
if numel(seed)~=6||any(~isfinite(seed))||~isreal(seed)
    error('pallet:InvalidJoint','逆解种子必须是六个有限实数。');
end
seed=seed(:)';
if isfield(m,'robot')
    q=pallet.toolboxIK(T,m,seed); solutions=q; return;
end
R=T(1:3,1:3)*m.toolTransform(1:3,1:3)';
w=T(1:3,4)-R*[m.flangeOffset+m.toolLength;0;-m.toolDrop];
rho=hypot(w(1),w(2)); z=w(3)-m.baseHeight; L2=m.upperArm; L3=m.forearm;
if rho<1e-10, yaw=seed(1); else, yaw=atan2(w(2),w(1)); end
solutions=zeros(0,6); geometricallyReachable=false;
for shoulder=0:1
    q1=yaw+shoulder*pi; radial=(-1)^shoulder*rho-m.shoulderOffset;
    c3=(radial^2+z^2-L2^2-L3^2)/(2*L2*L3);
    if abs(c3)>1+1e-10, continue; end
    c3=max(-1,min(1,c3)); geometricallyReachable=true;
    for elbow=[1 -1]
        theta3=elbow*acos(c3);
        theta2=atan2(z,radial)-atan2(L3*sin(theta3),L2+L3*cos(theta3));
        q2=pi/2-theta2; q3=-pi/2-theta3;
        c1=cos(q1); s1=sin(q1); c23=cos(q2+q3); s23=sin(q2+q3);
        R03=[c1*c23 -s1 c1*s23;s1*c23 c1 s1*s23;-s23 0 c23];
        W=R03'*R; sineB=hypot(W(2,1),W(3,1)); b=atan2(sineB,W(1,1));
        if sineB>1e-8
            a=atan2(W(2,1),-W(3,1)); c=atan2(W(1,2),W(1,3));
            wrists=[a b c;a+pi -b c+pi];
        else
            wrists=zeros(0,3);
            % At a singularity only the wrist sum/difference is observable.
            for a=[seed(4),0,m.qlim(4,:) ]
                if W(1,1)>0
                    c=atan2(W(3,2),W(2,2))-a; bp=0;
                else
                    delta=atan2(W(3,2),W(2,2)); c=a-delta; bp=pi;
                end
                wrists(end+1,:)=[a bp c]; %#ok<AGROW>
            end
        end
        for k=1:size(wrists,1)
            candidate=[q1 q2 q3 wrists(k,:)]; valid=true;
            for j=1:6
                turns=ceil((m.qlim(j,1)-candidate(j)-1e-10)/(2*pi)): ...
                      floor((m.qlim(j,2)-candidate(j)+1e-10)/(2*pi));
                if isempty(turns), valid=false; break; end
                choices=candidate(j)+2*pi*turns;
                [~,ix]=min(abs(choices-seed(j))); candidate(j)=choices(ix);
            end
            if valid && norm(pallet.fk(candidate,m)-T,'fro')<1e-7
                solutions(end+1,:)=candidate; %#ok<AGROW>
            end
        end
    end
end
if isempty(solutions)
    if ~geometricallyReachable, error('pallet:Unreachable','目标腕心超出机械臂可达范围。'); end
    error('pallet:JointLimits','目标几何可达，但所有解析逆解均超出关节限位。');
end
[~,i]=min(sum((solutions-seed).^2,2)); q=solutions(i,:);
end
