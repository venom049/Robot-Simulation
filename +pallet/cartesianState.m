function tr = cartesianState(tr,m)
%CARTESIANSTATE TCP velocity from J*qdot; acceleration by time differentiation.
n=numel(tr.t); tr.p=zeros(n,3); tr.v=zeros(n,3); tr.rpy=zeros(n,3);
for k=1:n
    T=pallet.fk(tr.q(k,:),m); R=T(1:3,1:3); tr.p(k,:)=T(1:3,4)';
    J=pallet.jacobian(tr.q(k,:),m); tr.v(k,:)=(J(1:3,:)*tr.qd(k,:)')';
    tr.rpy(k,:)=pallet.rpy(R);
end
tr.acc=zeros(n,3);
for j=1:3, tr.acc(:,j)=gradient(tr.v(:,j),tr.t); end
end
