function path=roundedPath(points,radius)
%ROUNDEDPATH G1-continuous 3-D line/arc path, parameterized by arc length.
if size(points,2)~=3||size(points,1)<2||any(~isfinite(points),'all')||~isscalar(radius)||radius<0||~isfinite(radius)
    error('pallet:InvalidPath','路径至少包含两个有限三维点，圆角半径不得为负。');
end
points=points([true;vecnorm(diff(points),2,2)>1e-10],:);
if size(points,1)<2, error('pallet:InvalidPath','路径长度为零。'); end
empty=struct('kind',"",'p0',zeros(1,3),'p1',zeros(1,3),'length',0, ...
    'center',zeros(1,3),'e1',zeros(1,3),'e2',zeros(1,3),'radius',0,'angle',0);
segments=repmat(empty,0,1); cursor=points(1,:);
for k=2:size(points,1)-1
    d1=points(k,:)-points(k-1,:); d2=points(k+1,:)-points(k,:);
    L1=norm(d1); L2=norm(d2); u=d1/L1; v=d2/L2;
    theta=acos(max(-1,min(1,dot(u,v))));
    if theta<1e-8, continue; end
    if theta>pi-1e-6, error('pallet:InvalidPath','路径包含无法圆角化的原路折返。'); end
    if radius==0
        addLine(cursor,points(k,:)); cursor=points(k,:); continue;
    end
    trim=min([radius*tan(theta/2),.40*L1,.40*L2]); rr=trim/tan(theta/2);
    A=points(k,:)-trim*u; B=points(k,:)+trim*v;
    normal=(v-dot(u,v)*u)/sin(theta); C=A+rr*normal;
    addLine(cursor,A);
    seg=empty; seg.kind="arc"; seg.p0=A; seg.p1=B; seg.center=C;
    seg.e1=(A-C)/rr; seg.e2=u; seg.radius=rr; seg.angle=theta; seg.length=rr*theta;
    segments(end+1)=seg; cursor=B; %#ok<AGROW>
end
addLine(cursor,points(end,:));
path.segments=segments; path.breaks=[0 cumsum([segments.length])];
path.length=path.breaks(end); path.arcCount=sum([segments.kind]=="arc");
    function addLine(a,b)
        if norm(b-a)<1e-10, return; end
        z=empty; z.kind="line"; z.p0=a; z.p1=b; z.length=norm(b-a);
        segments(end+1)=z;
    end
end
