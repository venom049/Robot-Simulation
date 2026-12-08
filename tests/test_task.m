function tests=test_task
tests=functiontests(localfunctions);
end

function testRoundedCornerGeometry(t)
path=pallet.roundedPath([0 0 0;1 0 0;1 1 0],.2);
verifyEqual(t,path.length,1.6+pi*.1,'AbsTol',1e-12);
[p,v]=pallet.evalPath(path,[0;path.length]);
verifyEqual(t,p,[0 0 0;1 1 0],'AbsTol',1e-12);
verifyEqual(t,v,[1 0 0;0 1 0],'AbsTol',1e-12);
for s=path.breaks(2:end-1)
    [pa,ta]=pallet.evalPath(path,s-1e-8); [pb,tb]=pallet.evalPath(path,s+1e-8);
    verifyLessThan(t,norm(pa-pb),3e-8);
    verifyLessThan(t,norm(ta-tb),2e-7);
end
end

function testInvalidScene(t)
m=pallet.model(); cfg=pallet.defaultConfig(); cfg.count=5;
verifyError(t,@()pallet.scene(cfg,m),'pallet:InvalidConfig');
cfg=pallet.defaultConfig(); cfg.box=[.5 .1 .1];
verifyError(t,@()pallet.scene(cfg,m),'pallet:InvalidConfig');
cfg=pallet.defaultConfig(); cfg.speed=NaN;
verifyError(t,@()pallet.scene(cfg,m),'pallet:InvalidConfig');
end

function testSixBoxTask(t)
m=pallet.model(); cfg=pallet.defaultConfig(); sc=pallet.scene(cfg,m);
tr=pallet.planTask(sc,m,cfg);
verifyEqual(t,tr.placed(end),6);
verifyEqual(t,tr.held(end),0);
verifyTrue(t,all(diff(tr.t)>0));
verifyLessThanOrEqual(t,max(abs(tr.qd)./m.vmax,[],'all'),1+1e-8);
verifyLessThanOrEqual(t,max(abs(tr.qdd)./m.amax,[],'all'),1+1e-8);
verifyTrue(t,all(tr.q>=m.qlim(:,1)'-1e-9 & tr.q<=m.qlim(:,2)'+1e-9,'all'));
verifyLessThan(t,tr.maxPoseError,1e-7);
verifyGreaterThan(t,tr.arcCount,0);
verifyEqual(t,sc.targetCenters(:,3),[.40;.40;.40;.50;.50;.50],'AbsTol',1e-12);
for i=1:6
    ix=find(tr.placed==i,1);
    verifyEqual(t,tr.p(ix,:),sc.targetTCP(i,:),'AbsTol',1e-7);
end
verifyEmpty(t,tr.collisions);
verifyEqual(t,unique(tr.held)',0:6);
end

function testPayloadCollisionDetected(t)
m=pallet.model(); cfg=pallet.defaultConfig(); sc=pallet.scene(cfg,m);
T=eye(4); T(1:3,1:3)=sc.R;
T(1:3,4)=sc.sourceTCP(2,:)'; q=pallet.ik(T,m,m.seed);
% Carry box 1 into box 2: robot TCP is reachable but payload overlaps.
hits=pallet.collisionCheck(q,m,sc,1,0);
verifyNotEmpty(t,hits);
end

function testAlternativeLayouts(t)
m=pallet.model();
for count=[8 12]
    cfg=pallet.defaultConfig(); cfg.count=count; cfg.columns=count/4; cfg.rows=2;
    sc=pallet.scene(cfg,m); tr=pallet.planTask(sc,m,cfg);
    verifyEqual(t,tr.placed(end),count); verifyEqual(t,tr.held(end),0);
    verifyEmpty(t,tr.collisions);
    verifyLessThanOrEqual(t,tr.maxJointSpeedRatio,1);
    verifyLessThanOrEqual(t,tr.maxJointAccelerationRatio,1);
end
end

function testTCPPenetration(t)
m=pallet.model(); cfg=pallet.defaultConfig(); sc=pallet.scene(cfg,m);
T=[sc.R sc.sourceTCP(1,:)';0 0 0 1];
q=pallet.ik(T,m,m.seed); verifyEmpty(t,pallet.collisionCheck(q,m,sc,0,0));
T(1,4)=T(1,4)+.005; q=pallet.ik(T,m,q);
verifyNotEmpty(t,pallet.collisionCheck(q,m,sc,0,0));
end

function testSmallArcAcceleration(t)
m=pallet.model(); cfg=pallet.defaultConfig(); cfg.speed=.5; cfg.dt=.1; cfg.cornerRadius=.0001;
sc=pallet.scene(cfg,m); tr=pallet.planTask(sc,m,cfg);
ix=find(tr.phase=="CP 搬运 / 1"); duration=tr.t(ix(end))-tr.t(ix(1)-1);
path=tr.paths{2};
for k=1:numel(path.segments)
    segment=path.segments(k);
    if segment.kind~="arc", continue; end
    distance=(path.breaks(k)+path.breaks(k+1))/2;
    lo=0; hi=duration;
    for n=1:55
        mid=(lo+hi)/2; s=pallet.timeLaw(mid,duration,'scurve');
        if s*path.length<distance, lo=mid; else, hi=mid; end
    end
    [~,sd,sdd]=pallet.timeLaw((lo+hi)/2,duration,'scurve');
    [p,tangent,curvature]=pallet.evalPath(path,distance);
    T=[sc.R p';0 0 0 1]; q=pallet.ik(T,m,tr.q(ix(1),:)); J=pallet.jacobian(q,m);
    velocity=tangent'*path.length*sd;
    acceleration=curvature'*(path.length*sd)^2+tangent'*path.length*sdd;
    qd=J\[velocity;0;0;0]; delta=1e-5;
    Jdot=(pallet.jacobian(q+delta*qd',m)-pallet.jacobian(q-delta*qd',m))/(2*delta);
    qdd=J\([acceleration;0;0;0]-Jdot*qd);
    verifyLessThanOrEqual(t,max(abs(qdd')./m.amax),1.001);
end
end
