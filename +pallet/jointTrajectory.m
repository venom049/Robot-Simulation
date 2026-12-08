function tr = jointTrajectory(q0,q1,T,dt,method,m)
%JOINTTRAJECTORY Synchronized PTP interpolation; duration fixed for fair comparison.
if ~isscalar(dt)||~isfinite(dt)||dt<=0, error('pallet:InvalidTime','采样周期必须为正。'); end
pallet.fk(q0,m); pallet.fk(q1,m); q0=q0(:)'; q1=q1(:)';
if any([q0;q1]<m.qlim(:,1)'-1e-10|[q0;q1]>m.qlim(:,2)'+1e-10,'all')
    error('pallet:JointLimits','PTP 端点超出关节限位。');
end
if ~isscalar(T)||~isfinite(T)||T<=0, error('pallet:InvalidTime','PTP 总时长必须为正。'); end
tr.t=linspace(0,T,ceil(T/dt)+1)';
[s,v,a,j]=pallet.timeLaw(tr.t,T,method); delta=q1-q0;
tr.q=q0+s*delta; tr.qd=v*delta; tr.qdd=a*delta; tr.qddd=j*delta;
if isfield(m,'robot') && strcmp(method,'quintic')
    [tr.q,tr.qd,tr.qdd]=jtraj(q0,q1,tr.t);
end
tr.method=string(method); tr=pallet.cartesianState(tr,m);
end
