function styleJoints(lines,n)
%STYLEJOINTS Reuse the line key for live charts and the exported profiles.
c=pallet.theme();
styles={'-','--','-.','-','--',':'};
markers={'none','none','none','o','s','^'};
for k=1:6
    set(lines(k),'Color',c.series(k,:),'LineStyle',styles{k},'LineWidth',1.25, ...
        'Marker',markers{k},'MarkerSize',4,'MarkerIndices',round(linspace(1,max(1,n),13)));
end
end
