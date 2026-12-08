function hits=collisionCheck(q,m,sc,held,placed)
%COLLISIONCHECK Conservative sampled link/AABB and payload/AABB checks.
% Intentional suction and payload/support contact is permitted, penetration is not.
[T,F]=pallet.fk(q,m); p=T(1:3,4)';
boxes=sc.obstacles; labels=sc.obstacleNames;
for i=1:sc.cfg.count
    if i==held, continue; end
    if i<=placed, c=sc.targetCenters(i,:); else, c=sc.sourceCenters(i,:); end
    boxes(end+1,:)=reshape([c-sc.cfg.box/2;c+sc.cfg.box/2],1,6); %#ok<AGROW>
    labels(end+1)="箱体 "+i; %#ok<AGROW>
end
shoulder=F(1:3,4,3)'; elbow=F(1:3,4,4)'; wrist=F(1:3,4,6)'; flange=F(1:3,4,7)';
% Offset bracket and neck stop behind the intentional suction contact disk.
neck=p-.030*T(1:3,3)'; bracket=neck+m.toolDrop*F(1:3,3,7)'; tip=p-.014*T(1:3,3)';
starts=[shoulder;elbow;wrist;flange;bracket;neck];
ends=[elbow;wrist;flange;bracket;neck;tip]; radii=[m.linkRadius .060 .018 .018 .012];
hits=strings(0,1);
normal=T(1:3,3)'; diskCenter=p-m.cupLength*normal/2;
diskExtent=m.cupLength*abs(normal)/2+m.cupRadius*sqrt(max(0,1-normal.^2));
disk=reshape([diskCenter-diskExtent;diskCenter+diskExtent],1,6);
for b=1:size(boxes,1)
    if all(p>boxes(b,[1 3 5])+1e-7 & p<boxes(b,[2 4 6])-1e-7)
        hits(end+1)="工具中心穿透 / "+labels(b); %#ok<AGROW>
    end
    overlap=min(disk([2 4 6]),boxes(b,[2 4 6]))-max(disk([1 3 5]),boxes(b,[1 3 5]));
    if all(overlap>1e-7), hits(end+1)="吸盘边缘 / "+labels(b); end %#ok<AGROW>
end
if disk(5)<-1e-7, hits(end+1)="吸盘 / 地面"; end
for j=1:size(starts,1)
    if min(starts(j,3),ends(j,3))-radii(j)<0
        hits(end+1)="连杆接近地面"; %#ok<AGROW>
    end
    for b=1:size(boxes,1)
        bounds=boxes(b,:)+radii(j)*[-1 1 -1 1 -1 1];
        if intersects(starts(j,:),ends(j,:),bounds)
            hits(end+1)="连杆 "+j+" / "+labels(b); %#ok<AGROW>
        end
    end
end
if held>0
    % Fixed +X front suction: box remains upright and ahead of the TCP.
    c=p+[sc.cfg.box(1)/2 0 0]; payload=reshape([c-sc.cfg.box/2;c+sc.cfg.box/2],1,6);
    for b=1:size(boxes,1)
        overlap=min(payload([2 4 6]),boxes(b,[2 4 6]))-max(payload([1 3 5]),boxes(b,[1 3 5]));
        if all(overlap>1e-7), hits(end+1)="搬运箱体 / "+labels(b); end %#ok<AGROW>
    end
    if payload(5)<-1e-7, hits(end+1)="搬运箱体 / 地面"; end
end
end

function yes=intersects(a,b,bounds)
lo=bounds([1 3 5]); hi=bounds([2 4 6]); delta=b-a; enter=0; leave=1;
for i=1:3
    if abs(delta(i))<1e-12
        if a(i)<lo(i)||a(i)>hi(i), yes=false; return; end
    else
        t=sort(([lo(i) hi(i)]-a(i))/delta(i)); enter=max(enter,t(1)); leave=min(leave,t(2));
        if enter>leave, yes=false; return; end
    end
end
yes=true;
end
