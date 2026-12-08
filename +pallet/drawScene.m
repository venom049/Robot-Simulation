function h=drawScene(ax,m,sc,q,held,placed,h)
%DRAWSCENE Render or update the same model used by the motion calculations.
if nargin<7||isempty(h)
    cla(ax); hold(ax,'on'); ax.Color=[.965 .977 .99];
    ax.FontName='Microsoft YaHei'; ax.FontSize=11;
    patch(ax,'XData',[-.6 1.55 1.55 -.6],'YData',[-1.35 -1.35 .75 .75], ...
        'ZData',[0 0 0 0],'FaceColor',[.88 .91 .94],'EdgeColor','none');
    for x=-.4:.2:1.5, plot3(ax,[x x],[-1.3 .7],[.001 .001],'Color',[.77 .82 .87]); end
    for y=-1.2:.2:.6, plot3(ax,[-.6 1.5],[y y],[.001 .001],'Color',[.77 .82 .87]); end
    for i=1:size(sc.obstacles,1)
        b=sc.obstacles(i,:); c=(b([1 3 5])+b([2 4 6]))/2; s=b([2 4 6])-b([1 3 5]);
        if i<=4, color=[.53 .62 .70]; else, color=[.20 .30 .42]; end
        block(ax,c,s,color);
    end
    text(ax,1.20,0,1.68,'三层货架 / PICK','FontName','Microsoft YaHei','Color',[.18 .26 .36],'FontSize',12,'HorizontalAlignment','center');
    text(ax,.82,-1.18,.42,'工作台 / STACK','FontName','Microsoft YaHei','Color',[.18 .26 .36],'FontSize',12,'HorizontalAlignment','center');
    for level=1:3
        text(ax,.98,-.55,sc.levels(level)+.13,sprintf('L%d',level),'FontWeight','bold','FontSize',11,'Color',[.2 .35 .5]);
    end
    h.meshes=pallet.meshes(m); h.links=gobjects(7,1);
    for j=1:7
        color=[.95 .32 .05]; if j==1||j==7, color=[.24 .28 .33]; end
        h.links(j)=patch(ax,'Faces',h.meshes{j}.faces,'Vertices',h.meshes{j}.vertices, ...
            'FaceColor',color,'EdgeColor','none','FaceLighting','gouraud','AmbientStrength',.45);
    end
    h.fixture=gobjects(3,1);
    for j=1:3, h.fixture(j)=tube(ax,[0 0 .5],[.1 0 .5],.018,[.25 .30 .35]); end
    h.cup=tube(ax,[.1 0 .5],[.12 0 .5],m.cupRadius,[.10 .15 .19]);
    camlight(ax,'headlight');
    h.boxes=gobjects(sc.cfg.count,1); h.labels=gobjects(sc.cfg.count,1);
    for i=1:sc.cfg.count
        h.boxes(i)=block(ax,sc.sourceCenters(i,:),sc.cfg.box,[.87 .47 .15]);
        h.labels(i)=text(ax,0,0,0,sprintf('%02d',i),'FontSize',10,'FontWeight','bold','Color',[.15 .19 .23],'HorizontalAlignment','center');
    end
    h.axes=gobjects(3,1); colors=[.85 .2 .2;.2 .65 .25;.18 .4 .9];
    for j=1:3, h.axes(j)=plot3(ax,[0 0],[0 0],[0 0],'LineWidth',2,'Color',colors(j,:)); end
    h.trace=plot3(ax,NaN,NaN,NaN,'-','Color',[.05 .56 .52],'LineWidth',1.5);
    h.fullPath=plot3(ax,NaN,NaN,NaN,':','Color',[.38 .58 .72],'LineWidth',.8);
    h.tcp=plot3(ax,0,0,0,'o','MarkerSize',5,'MarkerFaceColor',[1 .65 .08],'MarkerEdgeColor',[.3 .24 .1]);
    h.wristLabel=text(ax,0,0,0,'ABB IRB 1600','FontSize',10,'FontName','Microsoft YaHei','Color',[.1 .22 .35]);
    xlabel(ax,'X / m'); ylabel(ax,'Y / m'); zlabel(ax,'Z / m');
    axis(ax,'equal'); xlim(ax,[-.6 1.55]); ylim(ax,[-1.35 .75]); zlim(ax,[0 1.80]);
    view(ax,-55,23); grid(ax,'off'); ax.Box='off'; ax.Projection='perspective';
    ax.XColor=[.4 .47 .55]; ax.YColor=ax.XColor; ax.ZColor=ax.XColor;
end
[T,F]=pallet.fk(q,m); wrist=F(1:3,4,6)'; p=T(1:3,4)';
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
    elseif i<=placed, c=sc.targetCenters(i,:); color=[.10 .62 .49];
    else, c=sc.sourceCenters(i,:); color=[.87 .47 .15]; end
    set(h.boxes(i),'Vertices',vertices(c,sc.cfg.box),'FaceColor',color);
    set(h.labels(i),'Position',c+[0 0 sc.cfg.box(3)/2+.008]);
end
for j=1:3
    e=p+.1*T(1:3,j)'; set(h.axes(j),'XData',[p(1) e(1)],'YData',[p(2) e(2)],'ZData',[p(3) e(3)]);
end
set(h.tcp,'XData',p(1),'YData',p(2),'ZData',p(3));
set(h.wristLabel,'Position',wrist+[0 .02 .09]);
end

function obj=block(ax,c,s,color)
obj=patch(ax,'Vertices',vertices(c,s),'Faces',[1 2 3 4;5 8 7 6;1 5 6 2;2 6 7 3;3 7 8 4;4 8 5 1], ...
    'FaceColor',color,'EdgeColor',color*.65,'LineWidth',.6,'FaceLighting','none');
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
