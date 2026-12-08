function sc=scene(cfg,m)
%SCENE Parameter validation, shelf pickup positions and regular pallet layers.
values=[cfg.count cfg.columns cfg.rows cfg.box cfg.speed cfg.clearance cfg.cornerRadius cfg.dt];
if any(~isfinite(values))||numel(cfg.box)~=3||any(cfg.box<[.06 .06 .05])|| ...
        any(cfg.box>[.18 .16 .16])||cfg.count<6||cfg.count>12|| ...
        cfg.columns<1||cfg.columns>4||cfg.rows<1||cfg.rows>3|| ...
        any(mod([cfg.count cfg.columns cfg.rows],1)~=0)||cfg.speed<.05||cfg.speed>.5|| ...
        cfg.clearance<.15||cfg.clearance>.30||cfg.cornerRadius<=0||cfg.cornerRadius>.08||cfg.dt<.01||cfg.dt>.1
    error('pallet:InvalidConfig','参数无效：箱数 6–12；箱尺寸范围为 [0.06–0.18,0.06–0.16,0.05–0.16] m；速度 0.05–0.50 m/s。');
end
sc.cfg=cfg; sc.sourceCenters=zeros(cfg.count,3); sc.targetCenters=zeros(cfg.count,3);
sc.shelf=[1.00 1.40 -.52 .52 0 1.60]; sc.table=[.40 1.25 -1.15 -.60 .31 .35];
sc.levels=[.30 .72 1.14]; sc.sourceLayers=zeros(cfg.count,1);
sc.obstacles=sc.table; sc.obstacleNames="工作台台面";
for level=1:3
    sc.obstacles(end+1,:)=[sc.shelf(1:4),sc.levels(level)-.035,sc.levels(level)];
    sc.obstacleNames(end+1)="货架层板 "+level;
end
perLevel=ceil(cfg.count/3);
for i=1:cfg.count
    k=i-1; layer=floor(k/(cfg.columns*cfg.rows)); cellid=mod(k,cfg.columns*cfg.rows);
    sourceLayer=floor(k/perLevel)+1; lane=mod(k,perLevel);
    sc.sourceLayers(i)=sourceLayer;
    sc.sourceCenters(i,:)=[1.13,(lane-(perLevel-1)/2)*(cfg.box(2)+.08),sc.levels(sourceLayer)+cfg.box(3)/2];
    sc.targetCenters(i,:)=[.60+(cfg.columns-1-mod(cellid,cfg.columns))*(cfg.box(1)+.06), ...
        -.79-(cfg.rows-1-floor(cellid/cfg.columns))*(cfg.box(2)+.06),.35+(layer+.5)*cfg.box(3)];
end
sc.sourceTCP=sc.sourceCenters-[cfg.box(1)/2 0 0];
sc.targetTCP=sc.targetCenters-[cfg.box(1)/2 0 0];
sc.safeZ=max(.85,max(sc.targetCenters(:,3))+cfg.box(3)/2+cfg.clearance);
sc.clearX=.78; sc.lift=.025; sc.home=[.78 -.15 sc.safeZ]; sc.R=[0 0 1;0 1 0;-1 0 0];
sc.via=[.78 -.45 sc.safeZ];
sc.sourceApproach=[repmat(sc.clearX,cfg.count,1),sc.sourceTCP(:,2:3)];
% Four continuous uprights and top rails make this a rack, not stacked tables.
for x=[1.025 1.375]
    for y=[-.495 .495]
        sc.obstacles(end+1,:)=[x-.025 x+.025 y-.025 y+.025 0 1.60];
        sc.obstacleNames(end+1)="货架立柱";
    end
end
sc.obstacles(end+1,:)=[1 1.4 -.52 -.48 1.56 1.60]; sc.obstacleNames(end+1)="货架顶梁";
sc.obstacles(end+1,:)=[1 1.4 .48 .52 1.56 1.60]; sc.obstacleNames(end+1)="货架顶梁";
for b=sc.table'
    for x=[b(1)+.035,b(2)-.035]
        for y=[b(3)+.035,b(4)-.035]
            sc.obstacles(end+1,:)=[x-.025 x+.025 y-.025 y+.025 0 b(5)];
            sc.obstacleNames(end+1)="支撑立柱";
        end
    end
end
for i=1:cfg.count
    b=boxBounds(sc.sourceCenters(i,:),cfg.box);
    c=boxBounds(sc.targetCenters(i,:),cfg.box);
    if b(1)<sc.shelf(1)||b(2)>sc.shelf(2)||b(3)<sc.shelf(3)||b(4)>sc.shelf(4)|| ...
            c(1)<sc.table(1)||c(2)>sc.table(2)||c(3)<sc.table(3)||c(4)>sc.table(4)
        error('pallet:InvalidConfig','箱体排列超出货架或工作台。请减小尺寸、列数或行数。');
    end
end
% Validate every contact/clearance landmark before expensive path sampling.
pts=[sc.sourceTCP;sc.targetTCP;sc.sourceApproach; ...
     [sc.targetTCP(:,1:2),repmat(sc.safeZ,cfg.count,1)];sc.home;sc.via];
for k=1:size(pts,1)
    T=eye(4); T(1:3,1:3)=sc.R; T(1:3,4)=pts(k,:)';
    try
        pallet.ik(T,m,m.seed);
    catch e
        error('pallet:InvalidConfig','场景安全高度或箱体位置不可达：%s',e.message);
    end
end
end

function b=boxBounds(c,s)
b=reshape([c-s/2;c+s/2],1,6);
end
