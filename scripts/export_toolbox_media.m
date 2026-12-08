% Reproduce the complete toolbox deliverable, including real GUI screenshots.
root=fileparts(fileparts(mfilename('fullpath'))); addpath(root);
run_toolbox_demo;
folder=fullfile(root,'output','toolbox');
app=palletizer_gui('off','toolbox');
feval(app.PlanButton.ButtonPushedFcn,app.PlanButton,[]);
st=app.State(); assert(strlength(st.lastError)==0 && ~isempty(st.plan));
exportapp(app.Figure,fullfile(folder,'gui_snapshot.png'));
app.Timeline.Value=st.plan.duration; feval(app.Timeline.ValueChangedFcn,app.Timeline,[]);
assert(app.State().placed==6);
exportapp(app.Figure,fullfile(folder,'gui_completed.png'));
feval(app.VerifyButton.ButtonPushedFcn,app.VerifyButton,[]);
assert(app.State().verification.passed);
exportapp(app.Figure,fullfile(folder,'gui_verification.png'));
close(app.Figure);
filename=record_toolbox_demo;
v=VideoReader(filename); assert(abs(v.Duration-20)<.1);
v.CurrentTime=v.Duration/2; imwrite(readFrame(v),fullfile(folder,'video_preview.png'));
v.CurrentTime=max(0,v.Duration-2/v.FrameRate);
while hasFrame(v), last=readFrame(v); end
assert(std(double(last(:)))>10); imwrite(last,fullfile(folder,'video_final_frame.png'));
meta=struct('duration_s',v.Duration,'frameRate',v.FrameRate,'width',v.Width,'height',v.Height, ...
    'simulationDuration_s',st.plan.duration,'boxCount',st.scene.cfg.count,'readbackPassed',true);
fid=fopen(fullfile(folder,'video_metadata.json'),'w','n','UTF-8');
fprintf(fid,'%s',jsonencode(meta,'PrettyPrint',true)); fclose(fid);
disp(meta);
