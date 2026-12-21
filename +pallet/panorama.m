function bg=panorama(grid,root)
%PANORAMA Independent local scenery behind the simulation axes only.
bg=[];
folder=fullfile(root,'assets','environment');
files={'panorama.html','sky.png','ridge.png','town.png','court.png'};
if ~all(isfile(fullfile(folder,files))), return; end
c=pallet.theme();
bg=uihtml(grid,'Data',round(255*c.paper),'Tag','PalletPanorama','DataChangedFcn',@ready);
bg.Layout.Row=1; bg.Layout.Column=1;
bg.HTMLSource=fullfile(folder,files{1});
end

function ready(bg,~)
% Keep the native paper background and camera usable on unsupported hosts.
if isequal(bg.Data,'paper')
    delete(bg);
elseif isequal(bg.Data,'ready')
    page=bg.Parent.Parent;
    sendEventToHTMLSource(bg,'active',page.Parent.SelectedTab==page);
end
end
