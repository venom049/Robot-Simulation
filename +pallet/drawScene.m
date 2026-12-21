function h=drawScene(ax,m,sc,q,held,placed,h)
%DRAWSCENE Render or update the same model used by the motion calculations.
if nargin<7||isempty(h)
    c=pallet.theme();
    cla(ax); hold(ax,'on'); pallet.styleAxes(ax);
    ax.FontSize=10; ax.Color=c.paper;
    floorColor=c.floor;
    patch(ax,[-.60 1.55 1.55 -.60],[-1.35 -1.35 .75 .75],zeros(1,4),floorColor, ...
        'FaceLighting','none','EdgeColor',c.line);
    for x=-.4:.2:1.5, plot3(ax,[x x],[-1.35 .75],[.001 .001],'Color',floorColor*.915); end
    for y=-1.2:.2:.6, plot3(ax,[-.6 1.55],[y y],[.001 .001],'Color',floorColor*.915); end
    % The oblique shadows are purely visual. All solid bounds come from the scene.
    for i=1:size(sc.obstacles,1)
        b=sc.obstacles(i,:); center=(b([1 3 5])+b([2 4 6]))/2; s=b([2 4 6])-b([1 3 5]);
        if i<=4, color=c.deck; elseif i<=10, color=c.rack; else, color=c.slate; end
        block(ax,center,s,color);
        if i<=4 || b(5)==0
            shadow(ax,center(1:2),s(1:2),b(6),.11);
        end
        if b(5)==0
            block(ax,[center(1:2) .016],[.083 .083 .032],c.slate);
        end
    end
    shadow(ax,[0 0],[.51 .42],.05,.24);
    for b=[sc.shelf;sc.table]'
        xx=b([1 2 2 1 1])+[-.045;.045;.045;-.045;-.045];
        yy=b([3 3 4 4 3])+[-.045;-.045;.045;.045;-.045];
        plot3(ax,xx,yy,.004*ones(5,1),'-','Color',c.safety,'LineWidth',2.1,'HitTest','off');
        % Painted corner chevrons, outside the solid model and collision data.
        for edge=[1 3]
            dir=2-edge;
            for k=0:3
                a=xx(edge)+dir*(.008+.038*k); b0=yy(edge);
                patch(ax,a+dir*[0 .018 .034 .016],b0+dir*[-.016 -.016 .016 .016], ...
                    .007*ones(1,4),c.ink,'FaceLighting','none','EdgeColor','none','HitTest','off');
            end
        end
    end
    signArgs={'FontName',c.display,'FontWeight','bold','HorizontalAlignment','center','Clipping','off'};
    text(ax,1.2,0,1.775,'P I C K',signArgs{:},'Color',c.rack,'FontSize',14);
    text(ax,1.33,-1.28,.42,'STACK',signArgs{:},'Color',c.ink,'FontSize',11);
    for level=1:3
        text(ax,1.48,-.62,sc.levels(level)+.035,sprintf('L%d',level),signArgs{:},'FontSize',10,'Color',c.ink,'BackgroundColor',c.safety,'Margin',1);
    end
    h.meshes=pallet.meshes(m); h.links=gobjects(7,1);
    for j=1:7
        color=[1 .35 .045]; if j==1||j==7, color=c.ink; end
        h.links(j)=patch(ax,'Faces',h.meshes{j}.faces,'Vertices',h.meshes{j}.vertices, ...
            'FaceColor',color,'EdgeColor','none','FaceLighting','gouraud','AmbientStrength',.42, ...
            'DiffuseStrength',.72,'SpecularStrength',.20,'SpecularExponent',18);
    end
    h.fixture=gobjects(3,1);
    for j=1:3, h.fixture(j)=tube(ax,[0 0 .5],[.1 0 .5],.018,[.25 .30 .35]); end
    h.cup=tube(ax,[.1 0 .5],[.12 0 .5],m.cupRadius,[.10 .15 .19]);
    light(ax,'Position',[-1 -1 2.5],'Color',[1 .98 .95]);
    light(ax,'Position',[.5 1 .4],'Color',[.34 .42 .52]);
    h.armShadow=patch(ax,'XData',NaN,'YData',NaN,'ZData',NaN,'FaceLighting','none', ...
        'FaceColor',c.ink,'FaceAlpha',.15,'EdgeColor','none','HitTest','off');
    h.boxes=gobjects(sc.cfg.count,1); h.labels=gobjects(sc.cfg.count,1);
    for i=1:sc.cfg.count
        h.boxes(i)=block(ax,sc.sourceCenters(i,:),sc.cfg.box,[.80 .56 .31]);
        h.labels(i)=text(ax,0,0,0,sprintf('%02d',i),'FontName',c.mono,'FontSize',9,'FontWeight','bold','Color',c.ink,'HorizontalAlignment','center');
    end
    h.axes=gobjects(3,1); colors=[.78 .22 .13;.12 .55 .31;.14 .39 .85];
    for j=1:3, h.axes(j)=plot3(ax,[0 0],[0 0],[0 0],'LineWidth',2,'Color',colors(j,:)); end
    h.trace=plot3(ax,NaN,NaN,NaN,'-','Color',c.trace,'LineWidth',2.1);
    h.fullPath=plot3(ax,NaN,NaN,NaN,':','Color',[.24 .42 .59],'LineWidth',1.1);
    h.tcp=plot3(ax,0,0,0,'o','MarkerSize',5,'MarkerFaceColor',[1 .65 .08],'MarkerEdgeColor',[.3 .24 .1]);
    xlabel(ax,'X / m'); ylabel(ax,'Y / m'); zlabel(ax,'Z / m');
    axis(ax,'equal'); xlim(ax,[-.6 1.55]); ylim(ax,[-1.35 .75]); zlim(ax,[0 1.80]);
    view(ax,-40,19); grid(ax,'off'); ax.Box='off'; ax.Projection='perspective';
    ax.XTick=-.5:.5:1.5; ax.YTick=-1:.5:.5; ax.ZTick=0:.3:1.8;
end
[T,F]=pallet.fk(q,m); p=T(1:3,4)';
points=reshape(F(1:3,4,:),3,[])';
low=min(points,[],1)-.16; high=max(points,[],1)+.16;
xlim(ax,[min(-.6,min(low(1),p(1)-.1)),max(1.55,max(high(1),p(1)+.1))]);
ylim(ax,[min(-1.35,min(low(2),p(2)-.1)),max(.75,max(high(2),p(2)+.1))]);
zlim(ax,[min(0,min(low(3),p(3)-.1)),max(1.80,max(high(3),p(3)+.1))]);
for j=1:7
    v=h.meshes{j}.vertices*F(1:3,1:3,j)'+F(1:3,4,j)';
    set(h.links(j),'Vertices',v);
end
neck=p-.03*T(1:3,3)'; bracket=neck+m.toolDrop*F(1:3,3,7)';
nodes=[F(1:3,4,7)';bracket;neck;p];
for j=1:3
    radius=.018; if j==3, radius=.012; end
    [x,y,z]=tubeMesh(nodes(j,:),nodes(j+1,:),radius); set(h.fixture(j),'XData',x,'YData',y,'ZData',z);
end
[x,y,z]=tubeMesh(p-m.cupLength*T(1:3,3)',p,m.cupRadius); set(h.cup,'XData',x,'YData',y,'ZData',z);
for i=1:sc.cfg.count
    if i==held, c=p+[sc.cfg.box(1)/2 0 0]; color=[.98 .66 .12];
    elseif i<=placed, c=sc.targetCenters(i,:); color=[.16 .60 .51];
    else, c=sc.sourceCenters(i,:); color=[.80 .56 .31]; end
    set(h.boxes(i),'Vertices',vertices(c,sc.cfg.box),'FaceVertexCData',shades(color),'EdgeColor',color*.68);
    set(h.labels(i),'Position',c+[-sc.cfg.box(1)/2-.004 0 0]);
end
for j=1:3
    e=p+.1*T(1:3,j)'; set(h.axes(j),'XData',[p(1) e(1)],'YData',[p(2) e(2)],'ZData',[p(3) e(3)]);
end
set(h.tcp,'XData',p(1),'YData',p(2),'ZData',p(3));
% Project a coarse silhouette of the link centers onto the floor.
xy=points(:,1:2)+points(:,3)*[.19 .19];
outline=[xy+[.08 0];xy-[.08 0];xy+[0 .08];xy-[0 .08]];
idx=convhull(outline);
set(h.armShadow,'XData',outline(idx,1),'YData',outline(idx,2),'ZData',.004*ones(size(idx)));
end

function shadow(ax,xy,sz,z,alpha)
v=[-1 -1;1 -1;1 1;-1 1].*sz/2+xy;
v=[v;v+z*[.19 .19]];
ix=convhull(v);
patch(ax,v(ix,1),v(ix,2),.002*ones(size(ix)),[.11 .18 .24], ...
    'FaceAlpha',alpha,'FaceLighting','none','EdgeColor','none','HitTest','off');
end

function obj=block(ax,c,s,color)
obj=patch(ax,'Vertices',vertices(c,s),'Faces',[1 2 3 4;5 8 7 6;1 5 6 2;2 6 7 3;3 7 8 4;4 8 5 1], ...
    'FaceColor','flat','FaceVertexCData',shades(color),'EdgeColor',color*.68,'LineWidth',.5,'FaceLighting','none');
end
function rgb=shades(color)
rgb=[.58;1;.71;.78;.87;.92]*color;
end
function v=vertices(c,s)
v=[-1 -1 -1;1 -1 -1;1 1 -1;-1 1 -1;-1 -1 1;1 -1 1;1 1 1;-1 1 1].*s/2+c;
end
function obj=tube(ax,a,b,r,color)
[x,y,z]=tubeMesh(a,b,r); obj=surf(ax,x,y,z,'FaceColor',color,'EdgeColor','none');
end
function [x,y,z]=tubeMesh(a,b,r)
direction=b-a;
if norm(direction)<1e-10, direction=[0 0 1e-6]; b=a+direction; end
direction=direction/norm(direction); ref=[0 0 1];
if abs(dot(ref,direction))>.9, ref=[0 1 0]; end
u=cross(direction,ref); u=u/norm(u); v=cross(direction,u); theta=linspace(0,2*pi,25)';
circle=r*(cos(theta)*u+sin(theta)*v); A=circle+a; B=circle+b;
x=[A(:,1) B(:,1)]'; y=[A(:,2) B(:,2)]'; z=[A(:,3) B(:,3)]';
end
