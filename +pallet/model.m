function m=model()
%MODEL ABB IRB1600-10/1.45, pinned ROS-Industrial Xacro (Apache-2.0).
m.name='ABB IRB 1600-10/1.45';
m.origins=[0 0 0;.15 0 .4865;0 0 .700;.300 0 0;.300 0 0;.065 0 0];
m.axes=[0 0 1;0 1 0;0 1 0;1 0 0;0 1 0;1 0 0];
m.qlim=pi/180*[-180 180;-90 120;-245 65;-200 200;-115 115;-400 400];
m.vmax=pi/180*[180 180 185 385 400 460];
% Coursework planning limits, not manufacturer acceleration specifications.
m.amax=pi/180*[180 140 160 300 240 360];
m.shoulderOffset=.15; m.baseHeight=.4865; m.upperArm=.700; m.forearm=.600;
m.flangeOffset=.065; m.toolLength=.220; m.toolDrop=.080;
m.cupRadius=.024; m.cupLength=.008;
m.toolTransform=[0 0 1 m.toolLength;0 1 0 0;-1 0 0 -m.toolDrop;0 0 0 1];
m.linkRadius=[.10 .08]; m.nominalReach=1.45;
m.reachPose=[0 pi/2 -pi/2 0 0 0];
m.assetFolder=fullfile(fileparts(fileparts(mfilename('fullpath'))),'assets','abb_irb1600');
m.sourceCommit='eefdf01c956a6f2129aacb88d598201feff3cf19';
m.seed=pi/180*[0 30 20 0 -50 0];
end
