function meshes=meshes(m)
%MESHES Load original open-source ABB STL geometry in its native link frames.
persistent cached folder
% Serialized trajectories may come from another computer. Assets belong to
% this installed project, not the absolute path saved in an old MAT file.
localModel=pallet.model(); m.assetFolder=localModel.assetFolder;
if isempty(cached)||~strcmp(folder,m.assetFolder)
    names={'base_link','link_1','link_2','link_3','link_4','link_5','link_6'};
    cached=cell(7,1);
    for k=1:7
        tri=stlread(fullfile(m.assetFolder,[names{k},'.stl']));
        faces=tri.ConnectivityList; vertices=tri.Points;
        if size(faces,1)>2200, [faces,vertices]=reducepatch(faces,vertices,2200); end
        cached{k}=struct('faces',faces,'vertices',vertices);
    end
    folder=m.assetFolder;
end
meshes=cached;
end
