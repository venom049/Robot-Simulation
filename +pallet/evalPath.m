function [p,tangent,curvature]=evalPath(path,s)
%EVALPATH Position and first/second spatial derivatives with respect to length.
s=s(:);
if any(~isfinite(s))||any(s< -1e-9|s>path.length+1e-9)
    error('pallet:InvalidPath','弧长参数超出路径范围。');
end
s=max(0,min(path.length,s)); n=numel(s); p=zeros(n,3); tangent=p; curvature=p;
for k=1:n
    i=find(s(k)<=path.breaks(2:end)+1e-12,1); seg=path.segments(i);
    d=min(seg.length,max(0,s(k)-path.breaks(i)));
    if seg.kind=="line"
        tangent(k,:)=(seg.p1-seg.p0)/seg.length; p(k,:)=seg.p0+d*tangent(k,:);
    else
        theta=d/seg.radius; radial=cos(theta)*seg.e1+sin(theta)*seg.e2;
        p(k,:)=seg.center+seg.radius*radial;
        tangent(k,:)=-sin(theta)*seg.e1+cos(theta)*seg.e2;
        curvature(k,:)=-radial/seg.radius;
    end
end
end
