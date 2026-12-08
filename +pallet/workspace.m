function ws=workspace(m,n)
%WORKSPACE Deterministic joint-limit Monte Carlo, plus a constructive reach witness.
if nargin<2, n=12000; end
old=rng; cleanup=onCleanup(@()rng(old)); %#ok<NASGU>
rng(2026); q=m.qlim(:,1)'+rand(n,6).*(m.qlim(:,2)-m.qlim(:,1))';
q=[q;m.reachPose]; p=zeros(n+1,3);
for k=1:n+1, T=pallet.fk(q(k,:),m); p(k,:)=T(1:3,4)'; end
ws.points=p; ws.q=q; ws.maxHorizontalRadius=max(hypot(p(:,1),p(:,2)));
ws.maxBaseDistance=max(vecnorm(p,2,2)); ws.sampleCount=n+1;
end
