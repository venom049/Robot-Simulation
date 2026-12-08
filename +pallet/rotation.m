function R=rotation(axis,angle)
%ROTATION Rodrigues rotation for a unit axis; base MATLAB only.
axis=axis(:); K=[0 -axis(3) axis(2);axis(3) 0 -axis(1);-axis(2) axis(1) 0];
R=eye(3)+sin(angle)*K+(1-cos(angle))*(K*K);
end
