function styleAxes(ax)
%STYLEAXES Apply after plotting so the axes reset does not erase the theme.
c=pallet.theme();
set(ax,'Color',c.paper,'XColor',c.ink,'YColor',c.ink,'ZColor',c.ink, ...
    'GridColor',c.ink,'GridAlpha',.13,'FontName',c.font,'FontSize',10, ...
    'ColorOrder',c.series,'Box','off','TickDir','out');
for a=ax(:)'
    a.Title.Color=c.ink;
    if ~isempty(a.Legend)
        set(a.Legend,'TextColor',c.ink,'Color',c.paper,'Box','off','FontName',c.font);
    end
end
end
