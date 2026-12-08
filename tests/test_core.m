function tests = test_core
tests = functiontests(localfunctions);
end

function testRandomExactWristSingularities(t)
m=pallet.model(); old=rng; cleanup=onCleanup(@()rng(old)); %#ok<NASGU>
rng(30);
for k=1:100
    q=m.qlim(:,1)'+rand(1,6).*(m.qlim(:,2)-m.qlim(:,1))';
    for angle=[0 1e-10 -1e-10]
        q(5)=angle; T=pallet.fk(q,m); actual=pallet.ik(T,m,q);
        verifyLessThan(t,norm(pallet.fk(actual,m)-T,'fro'),1e-7);
        verifyLessThan(t,norm(actual-q),1e-6);
    end
end
end

function testKnownZeroPose(t)
% Independent all-zero and horizontal-extension fixtures from ABB Xacro.
m = pallet.model();
T = pallet.fk(zeros(1,6),m);
verifyEqual(t,T,[0 0 1 1.035;0 1 0 0;-1 0 0 1.1065;0 0 0 1],'AbsTol',1e-12);
T = pallet.fk([0 pi/2 -pi/2 0 0 0],m);
verifyEqual(t,T(1:3,4),[1.735;0;.4065],'AbsTol',1e-12);
verifyEqual(t,m.name,'ABB IRB 1600-10/1.45');
end

function testCanonicalRPYAtPitchSingularity(t)
R=[0 0 1;0 1 0;-1 0 0];
verifyEqual(t,pallet.rpy(R),[0 pi/2 0],'AbsTol',1e-12);
m=pallet.model(); T=[R [.78;-.15;.85];0 0 0 1]; q=pallet.ik(T,m,m.seed);
actual=pallet.fk(q,m);
verifyEqual(t,pallet.rpy(actual(1:3,1:3)),[0 pi/2 0],'AbsTol',1e-10);
end

function testAnalyticInverseRoundTrip(t)
m=pallet.model(); rng(17);
for k=1:100
    q=m.qlim(:,1)'+rand(1,6).*(m.qlim(:,2)-m.qlim(:,1))';
    T=pallet.fk(q,m);
    [sol,solutions]=pallet.ik(T,m,q+.03);
    verifyLessThan(t,norm(pallet.fk(sol,m)-T,'fro'),1e-8);
    verifyGreaterThan(t,size(solutions,1),0);
    verifyTrue(t,all(sol>=m.qlim(:,1)'-1e-10 & sol<=m.qlim(:,2)'+1e-10));
end
end

function testWristSingularities(t)
m=pallet.model();
for b=[0,1e-10,-1e-10]
    q=[.4 .8 -1.3 .7 b -.4]; T=pallet.fk(q,m);
    sol=pallet.ik(T,m,q);
    verifyLessThan(t,norm(pallet.fk(sol,m)-T,'fro'),1e-8);
    verifyLessThan(t,norm(sol-q),1e-6);
end
end

function testUnreachableAndInvalidInput(t)
m=pallet.model(); T=eye(4); T(1,4)=5;
verifyError(t,@()pallet.ik(T,m,zeros(1,6)),'pallet:Unreachable');
T=eye(4); T(1,1)=2;
verifyError(t,@()pallet.ik(T,m,zeros(1,6)),'pallet:InvalidPose');
verifyError(t,@()pallet.fk([NaN zeros(1,5)],m),'pallet:InvalidJoint');
end

function testJacobianAgainstPoseDifference(t)
m=pallet.model(); q=[.3 .9 -1.4 .4 1.1 -.7];
J=pallet.jacobian(q,m); h=1e-6; T=pallet.fk(q,m);
for i=1:6
    dq=zeros(1,6); dq(i)=h;
    Tp=pallet.fk(q+dq,m); Tm=pallet.fk(q-dq,m);
    v=(Tp(1:3,4)-Tm(1:3,4))/(2*h);
    W=((Tp(1:3,1:3)-Tm(1:3,1:3))/(2*h))*T(1:3,1:3)';
    verifyEqual(t,J(:,i),[v;W(3,2);W(1,3);W(2,1)],'AbsTol',1e-8);
end
end

function testTimeLaws(t)
T=4; time=linspace(0,T,4001)';
for method=["cubic","quintic","scurve"]
    [s,v,a,j]=pallet.timeLaw(time,T,method);
    verifyEqual(t,s([1 end]),[0;1],'AbsTol',1e-12);
    verifyEqual(t,v([1 end]),[0;0],'AbsTol',1e-12);
    verifyGreaterThanOrEqual(t,min(diff(s)),-1e-12);
    verifyLessThan(t,abs(trapz(time,v)-1),1e-6);
    verifyTrue(t,all(isfinite([s;v;a;j])));
    if method~="cubic", verifyEqual(t,a([1 end]),[0;0],'AbsTol',1e-12); end
end
[~,~,a]=pallet.timeLaw([0;4],4,'cubic');
verifyEqual(t,a,[.375;-.375],'AbsTol',1e-12);
% Seven-segment profile must have constant jerk within phases, not quintic relabelled.
[~,~,~,j]=pallet.timeLaw([.1;.2;.6;1.1;1.7],4,'scurve');
verifyEqual(t,j(1),j(2),'AbsTol',1e-12);
verifyEqual(t,j([3 5]),[0;0],'AbsTol',1e-12);
verifyLessThan(t,j(4),0);
end

function testJointTrajectoryEndpoints(t)
m=pallet.model(); q0=[0 .9 -1.3 0 1.5 0]; q1=[.6 .6 -1.1 .1 1.2 -.3];
tr=pallet.jointTrajectory(q0,q1,4,.02,'quintic',m);
verifyEqual(t,tr.q([1 end],:),[q0;q1],'AbsTol',1e-12);
verifyLessThan(t,max(abs(tr.qd([1 end],:)),[],'all'),1e-12);
T0=pallet.fk(q0,m);
verifyEqual(t,tr.p(1,:),T0(1:3,4)','AbsTol',1e-12);
end
