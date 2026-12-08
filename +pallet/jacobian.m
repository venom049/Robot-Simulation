function J = jacobian(q,m)
%JACOBIAN Geometric Jacobian in the base frame, linear rows then angular rows.
if isfield(m,'robot')
    pallet.fk(q,m); J=m.robot.jacob0(q(:)'); return;
end
[T,F]=pallet.fk(q,m); J=zeros(6,6); p=T(1:3,4);
for i=1:6
    axis=F(1:3,1:3,i+1)*m.axes(i,:)'; origin=F(1:3,4,i+1);
    J(:,i)=[cross(axis,p-origin);axis];
end
end
