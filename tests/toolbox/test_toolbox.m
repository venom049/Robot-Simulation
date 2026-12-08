function tests=test_toolbox
tests=functiontests(localfunctions);
end

function setupOnce(t)
setup_robotics_toolbox;
t.TestData.self=pallet.model();
t.TestData.tb=pallet.toolboxModel();
end

function testDHAgainstOriginalXacro(t)
m=t.TestData.self; tb=t.TestData.tb;
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
fixture=jsondecode(fileread(fullfile(root,'tests','fixtures','abb_fk.json')));
% Compare original link origins, not another DH implementation.
for k=1:numel(fixture.fixtures)
    sample=fixture.fixtures(k);
    actual=tb.robot.fkine(sample.q);
    verifyEqual(t,actual,sample.flange*m.toolTransform,'AbsTol',2e-12);
end
end

function testForwardJacobianAndInverse(t)
old=rng; cleanup=onCleanup(@()rng(old)); %#ok<NASGU>
rng(81); m=t.TestData.self; tb=t.TestData.tb;
for k=1:30
    q=m.qlim(:,1)'+(.15+.7*rand(1,6)).*diff(m.qlim,1,2)';
    T=pallet.fk(q,m);
    verifyEqual(t,pallet.fk(q,tb),T,'AbsTol',2e-12);
    verifyEqual(t,pallet.jacobian(q,tb),pallet.jacobian(q,m),'AbsTol',2e-12);
    qi=pallet.ik(T,tb,q+[.02 -.025 .018 .02 -.015 .01]);
    verifyLessThan(t,norm(pallet.fk(qi,m)-T,'fro'),1e-7);
    verifyTrue(t,all(qi>=m.qlim(:,1)'-1e-10 & qi<=m.qlim(:,2)'+1e-10));
end
end

function testToolboxQuintic(t)
m=t.TestData.self; tb=t.TestData.tb;
a=pallet.jointTrajectory(m.seed,m.seed+.1,4,.01,'quintic',m);
b=pallet.jointTrajectory(m.seed,m.seed+.1,4,.01,'quintic',tb);
verifyEqual(t,b.q,a.q,'AbsTol',1e-12);
verifyEqual(t,b.qd,a.qd,'AbsTol',1e-12);
verifyEqual(t,b.qdd,a.qdd,'AbsTol',1e-12);
verifyEqual(t,b.p,a.p,'AbsTol',1e-12);
end

function testInvalidAndUnreachable(t)
tb=t.TestData.tb; T=eye(4); T(1,4)=20;
verifyError(t,@()pallet.ik(T,tb,tb.seed),'pallet:Unreachable');
verifyError(t,@()pallet.ik(zeros(4),tb,tb.seed),'pallet:InvalidPose');
verifyError(t,@()pallet.fk([NaN zeros(1,5)],tb),'pallet:InvalidJoint');
end

function testWorkspaceMatches(t)
a=pallet.workspace(t.TestData.self,500); b=pallet.workspace(t.TestData.tb,500);
verifyEqual(t,b.points,a.points,'AbsTol',2e-12);
verifyGreaterThan(t,b.maxHorizontalRadius,1);
end
