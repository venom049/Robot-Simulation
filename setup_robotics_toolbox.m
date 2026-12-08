function info=setup_robotics_toolbox(rvcRoot)
%SETUP_ROBOTICS_TOOLBOX Initialize the course RVC1 toolbox for this session.
% Pass the rvctools folder explicitly, or set the RVC_ROOT environment variable.
if nargin<1, rvcRoot=getenv('RVC_ROOT'); end
if isempty(rvcRoot) && isempty(which('SerialLink'))
    rvcRoot=fullfile(getenv('USERPROFILE'),'Documents','Codex','MATLAB-Toolboxes','RVC1','rvctools');
end
if ~isempty(rvcRoot)
    script=fullfile(rvcRoot,'startup_rvc.m');
    if ~isfile(script)
        error('pallet:MissingToolbox','未找到 RVC1。按课件安装后运行 setup_robotics_toolbox(''你的 rvctools 文件夹'')。');
    end
    run(script);
end
if isempty(which('SerialLink')) || isempty(which('Link')) || isempty(which('jtraj'))
    error('pallet:MissingToolbox','请先按课件运行 RVC1/rvctools/startup_rvc.m。');
end
v=ver('robot');
if isempty(v) || ~strcmp(v(1).Version,'9.10.0')
    error('pallet:ToolboxVersion','本项目对照使用课件 RVC1 / RTB 9.10，请切换到该版本。');
end
info=struct('name',v(1).Name,'version',v(1).Version,'serialLink',which('SerialLink'), ...
    'matlab',version,'course','RVC1, course modelling PDF pages 2-7');
addpath(fullfile(fileparts(mfilename('fullpath')),'third_party'));
end
