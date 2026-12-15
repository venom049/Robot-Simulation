function plotComparison(ax,data)
%PLOTCOMPARISON 3-D TCP path and scalar displacement, speed, acceleration.
c=pallet.theme();
colors=[c.ochre;c.blue;c.ink]; styles={'--','-',':'}; markers={'s','none','o'};
names={'三次多项式','五次多项式','七段 S 曲线'};
for i=1:4, cla(ax(i)); hold(ax(i),'on'); grid(ax(i),'on'); ax(i).FontName='Microsoft YaHei'; end
for k=1:3
    tr=data{k}; args={'Color',colors(k,:),'LineStyle',styles{k},'LineWidth',1.6, ...
        'Marker',markers{k},'MarkerSize',4,'MarkerIndices',round(linspace(k,numel(tr.t),8))};
    plot3(ax(1),tr.p(:,1),tr.p(:,2),tr.p(:,3),args{:});
    plot(ax(2),tr.t,vecnorm(tr.p-tr.p(1,:),2,2),args{:});
    plot(ax(3),tr.t,vecnorm(tr.v,2,2),args{:});
    plot(ax(4),tr.t,vecnorm(tr.acc,2,2),args{:});
end
title(ax(1),'末端空间路径（几何路径重合）'); xlabel(ax(1),'X / m'); ylabel(ax(1),'Y / m'); zlabel(ax(1),'Z / m'); view(ax(1),35,25);
titles={'','距起点距离','末端速度','末端加速度'}; units={'','m','m/s','m/s²'};
for i=2:4, title(ax(i),titles{i}); xlabel(ax(i),'时间 / s'); ylabel(ax(i),units{i}); end
legend(ax(2),names,'Location','southoutside','Orientation','horizontal','FontSize',9);
pallet.styleAxes(ax);
end
