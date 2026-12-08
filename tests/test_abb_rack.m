function tests=test_abb_rack
tests=functiontests(localfunctions);
end

function testShelfHasThreeRealLevels(t)
m=pallet.model(); cfg=pallet.defaultConfig(); sc=pallet.scene(cfg,m);
verifyEqual(t,numel(unique(sc.sourceCenters(:,3))),3);
verifyEqual(t,sort(sc.sourceCenters(:,3)),[.35;.35;.77;.77;1.19;1.19],'AbsTol',1e-12);
verifyGreaterThanOrEqual(t,size(sc.obstacles,1),12);
verifyEqual(t,sc.sourceTCP,sc.sourceCenters-[cfg.box(1)/2 0 0],'AbsTol',1e-12);
verifyEqual(t,sc.R(:,3),[1;0;0],'AbsTol',1e-12);
end

function testOriginalMeshAssets(t)
m=pallet.model();
verifyTrue(t,isfile(fullfile(m.assetFolder,'irb1600_10_145_macro.xacro')));
verifyTrue(t,isfile(fullfile(m.assetFolder,'LICENSE')));
verifyEqual(t,numel(dir(fullfile(m.assetFolder,'*.stl'))),7);
end

function testRelocatedSimulationUsesLocalMeshes(t)
m=pallet.model(); m.assetFolder=fullfile(tempname,'old-installation');
meshes=pallet.meshes(m);
verifyEqual(t,numel(meshes),7);
verifyGreaterThan(t,size(meshes{3}.vertices,1),100);
end

function testAgainstOriginalXacroFrames(t)
data=jsondecode(fileread(fullfile(fileparts(mfilename('fullpath')),'fixtures','abb_fk.json')));
m=pallet.model();
for k=1:numel(data.fixtures)
    reference=data.fixtures(k);
    T=pallet.fk(reference.q,m)/m.toolTransform;
    verifyEqual(t,T,reference.flange,'AbsTol',2e-12);
end
end

function testUpperShelfIsAnObstacle(t)
m=pallet.model(); cfg=pallet.defaultConfig(); sc=pallet.scene(cfg,m);
T=[sc.R,[1.08;.09;sc.levels(2)-.01];0 0 0 1]; q=pallet.ik(T,m,m.seed);
hits=pallet.collisionCheck(q,m,sc,0,0);
verifyTrue(t,any(contains(hits,'货架层板 2')));
end

function testExtractBeforeChangingShelfHeight(t)
m=pallet.model(); cfg=pallet.defaultConfig(); sc=pallet.scene(cfg,m); tr=pallet.planTask(sc,m,cfg);
for i=1:cfg.count
    inside=tr.held==i & tr.p(:,1)+cfg.box(1)>sc.shelf(1) & abs(tr.p(:,2)-sc.sourceTCP(i,2))<cfg.box(2)/2;
    verifyTrue(t,any(inside));
    verifyLessThanOrEqual(t,max(abs(tr.p(inside,3)-sc.sourceTCP(i,3))),sc.lift+1e-6);
end
end

function testSuctionDiskAtMinimumBoxHeight(t)
m=pallet.model(); cfg=pallet.defaultConfig(); cfg.box(3)=.05; sc=pallet.scene(cfg,m);
verifyLessThanOrEqual(t,m.cupRadius,cfg.box(3)/2);
T=[sc.R sc.sourceTCP(1,:)';0 0 0 1]; q=pallet.ik(T,m,m.seed);
verifyEmpty(t,pallet.collisionCheck(q,m,sc,0,0));
% Cup edge clips the shelf although its centre remains outside the box.
T(1,4)=T(1,4)-.03; T(3,4)=sc.levels(1)+.020; q=pallet.ik(T,m,q);
verifyTrue(t,any(contains(pallet.collisionCheck(q,m,sc,0,0),'吸盘')));
tr=pallet.planTask(sc,m,cfg); verifyEqual(t,tr.placed(end),6);
end
