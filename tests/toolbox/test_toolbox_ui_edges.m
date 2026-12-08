function tests=test_toolbox_ui_edges
tests=functiontests(localfunctions);
end

function testFailedSwitchKeepsSelfMode(t)
app=palletizer_gui('off'); clean=onCleanup(@()closeIfValid(app.Figure)); %#ok<NASGU>
previous=getenv('RVC_ROOT'); restore=onCleanup(@()setenv('RVC_ROOT',previous)); %#ok<NASGU>
setenv('RVC_ROOT',fullfile(tempname,'missing-rvc'));
app.Backend.Value='toolbox'; feval(app.Backend.ValueChangedFcn,app.Backend,[]);
verifyEqual(t,app.State().backend,'self'); verifyEqual(t,app.Backend.Value,'self');
verifyGreaterThan(t,strlength(app.State().lastError),0);
verifyEqual(t,char(app.PlanButton.Enable),'on');
verifyFalse(t,app.State().busy);
end

function testCloseDuringBackendChange(t)
app=palletizer_gui('off'); clean=onCleanup(@()closeIfValid(app.Figure)); %#ok<NASGU>
closer=timer('StartDelay',0,'TimerFcn',@(~,~)closeIfValid(app.Figure));
timerCleanup=onCleanup(@()delete(closer)); %#ok<NASGU>
callback=app.Backend.ValueChangedFcn; app.Backend.Value='toolbox';
start(closer); feval(callback,[],[]);
verifyFalse(t,isgraphics(app.Figure));
end

function testCloseDuringVerification(t)
app=palletizer_gui('off'); clean=onCleanup(@()closeIfValid(app.Figure)); %#ok<NASGU>
closer=timer('StartDelay',0,'TimerFcn',@(~,~)closeIfValid(app.Figure));
timerCleanup=onCleanup(@()delete(closer)); %#ok<NASGU>
callback=app.VerifyButton.ButtonPushedFcn;
start(closer); feval(callback,[],[]);
verifyFalse(t,isgraphics(app.Figure));
end

function closeIfValid(fig)
if isgraphics(fig), close(fig); end
end
