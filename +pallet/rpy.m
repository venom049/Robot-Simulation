function angles=rpy(R)
%RPY ZYX Euler angles [roll pitch yaw], canonical roll=0 at gimbal lock.
horizontal=hypot(R(1,1),R(2,1)); pitch=atan2(-R(3,1),horizontal);
if horizontal<1e-10
    roll=0; yaw=atan2(-R(1,2),R(2,2));
else
    roll=atan2(R(3,2),R(3,3)); yaw=atan2(R(2,1),R(1,1));
end
angles=[roll pitch yaw];
end
