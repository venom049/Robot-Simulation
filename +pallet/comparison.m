function data=comparison(m,sc)
%COMPARISON Identical PTP endpoints and duration for all three time laws.
T=eye(4); T(1:3,1:3)=sc.R; T(1:3,4)=sc.home';
q0=pallet.ik(T,m,m.seed); T(1:3,4)=sc.sourceApproach(1,:)';
q1=pallet.ik(T,m,q0); methods={'cubic','quintic','scurve'};
data=cell(1,3);
for k=1:3, data{k}=pallet.jointTrajectory(q0,q1,4,.01,methods{k},m); end
end
