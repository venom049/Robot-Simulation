function [T,frames] = fk(q,m)
%FK Multiply original ABB joint-origin/axis transforms, then the tool mount.
if ~isnumeric(q)||numel(q)~=6||~isreal(q)||any(~isfinite(q))
    error('pallet:InvalidJoint','关节角必须是六个有限实数。');
end
q=q(:)';
if isfield(m,'robot') && nargout<2
    T=m.robot.fkine(q); return;
end
T=eye(4); frames=zeros(4,4,7); frames(:,:,1)=T;
for i=1:6
    A=[pallet.rotation(m.axes(i,:),q(i)),m.origins(i,:)';0 0 0 1];
    T=T*A; frames(:,:,i+1)=T;
end
T=T*m.toolTransform;
% Original joint frames locate the vendor meshes; TCP comes from the backend.
if isfield(m,'robot'), T=m.robot.fkine(q); end
end
