function m=toolboxModel()
%TOOLBOXMODEL Independent standard-DH ABB model in the course RTB 9.10.
setup_robotics_toolbox;
m=pallet.model();
% Columns: a, alpha, d, joint-angle offset. q uses the original ABB axes.
m.dh=[.15 -pi/2 .4865 0; .7 0 0 -pi/2; 0 pi/2 0 pi; ...
      0 -pi/2 .6 0; 0 pi/2 0 0; 0 0 .065 0];
for j=1:6
    links(j)=Link([0 m.dh(j,3) m.dh(j,1) m.dh(j,2) 0 m.dh(j,4)],'standard'); %#ok<AGROW>
    links(j).qlim=m.qlim(j,:);
end
m.robot=SerialLink(links,'name','ABB IRB1600 RTB9','manufacturer','ABB');
% DH frame 6 has x=-z_flange, y=y_flange, z=x_flange.
m.dhToFlange=[0 0 -1 0;0 1 0 0;1 0 0 0;0 0 0 1];
m.robot.tool=m.dhToFlange*m.toolTransform;
m.backend='Peter Corke RTB 9.10';
end
