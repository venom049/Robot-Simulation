function tests=test_gui
tests=functiontests(localfunctions);
end

function testManualControlInvalidatesPlan(t)
app=palletizer_gui('off'); clean=onCleanup(@()deleteIfValid(app.Figure)); %#ok<NASGU>
app.JointFields(1).Value=25;
feval(app.JointFields(1).ValueChangedFcn,app.JointFields(1),[]);
state=app.State(); verifyEqual(t,state.q(1),25*pi/180,'AbsTol',1e-10);
verifyEqual(t,char(app.PlayButton.Enable),'off');
verifyEqual(t,app.JointSliders(1).Value,25,'AbsTol',1e-10);
end

function testPlanPlaybackResetAndClose(t)
app=palletizer_gui('off'); clean=onCleanup(@()deleteIfValid(app.Figure)); %#ok<NASGU>
feval(app.PlanButton.ButtonPushedFcn,app.PlanButton,[]);
state=app.State(); verifyEqual(t,state.lastError,""); verifyNotEmpty(t,state.plan);
app.Timeline.Value=state.plan.t(end);
feval(app.Timeline.ValueChangedFcn,app.Timeline,[]);
state=app.State(); verifyEqual(t,state.placed,6); verifyEqual(t,state.held,0);
feval(app.ResetButton.ButtonPushedFcn,app.ResetButton,[]);
state=app.State(); verifyEqual(t,state.placed,0); verifyEqual(t,state.index,1);
feval(app.PlayButton.ButtonPushedFcn,app.PlayButton,[]); pause(.18);
feval(app.PauseButton.ButtonPushedFcn,app.PauseButton,[]);
verifyEqual(t,app.Timer.Running,'off');
timerHandle=app.Timer; close(app.Figure); verifyFalse(t,isvalid(timerHandle));
end

function testInvalidInputDoesNotLeaveStalePlan(t)
app=palletizer_gui('off'); clean=onCleanup(@()deleteIfValid(app.Figure)); %#ok<NASGU>
feval(app.PlanButton.ButtonPushedFcn,app.PlanButton,[]);
app.ConfigFields.columns.Value=4; app.ConfigFields.length.Value=.18;
feval(app.ConfigFields.length.ValueChangedFcn,app.ConfigFields.length,[]);
verifyEmpty(t,app.State().plan);
feval(app.PlanButton.ButtonPushedFcn,app.PlanButton,[]);
state=app.State(); verifyGreaterThan(t,strlength(state.lastError),0); verifyEmpty(t,state.plan);
verifyEqual(t,char(app.PlanButton.Enable),'on'); verifyEqual(t,char(app.PlayButton.Enable),'off');
end

function deleteIfValid(fig)
if isgraphics(fig), close(fig); end
end

function testManualReachRemainsVisible(t)
app=palletizer_gui('off'); clean=onCleanup(@()deleteIfValid(app.Figure)); %#ok<NASGU>
for yaw=[0 150 -150]
    q=[yaw 90 -90 0 0 0];
    for j=1:6
        app.JointFields(j).Value=q(j);
        feval(app.JointFields(j).ValueChangedFcn,app.JointFields(j),[]);
    end
    T=pallet.fk(q*pi/180,pallet.model()); p=T(1:3,4);
    limits=[app.SceneAxes.XLim;app.SceneAxes.YLim;app.SceneAxes.ZLim];
    verifyTrue(t,all(p>=limits(:,1)&p<=limits(:,2)));
end
end

function testConfigInvalidatesComparison(t)
app=palletizer_gui('off'); clean=onCleanup(@()deleteIfValid(app.Figure)); %#ok<NASGU>
feval(app.PlanButton.ButtonPushedFcn,app.PlanButton,[]);
app.ConfigFields.height.Value=.12;
feval(app.ConfigFields.height.ValueChangedFcn,app.ConfigFields.height,[]);
children=app.Tabs.Children; cmpTab=children(strcmp({children.Title},'三种 PTP 插补'));
axesList=findall(cmpTab,'-isa','matlab.ui.control.UIAxes');
verifyEqual(t,numel(axesList),4);
for ax=axesList'
    lines=findall(ax,'Type','line');
    for line=lines'
        verifyTrue(t,isempty(line.XData)||all(isnan(line.XData)));
    end
end
end

function testCloseDuringPlanning(t)
app=palletizer_gui('off'); clean=onCleanup(@()deleteIfValid(app.Figure)); %#ok<NASGU>
closer=timer('StartDelay',.05,'TimerFcn',@(~,~)close(app.Figure));
timerCleanup=onCleanup(@()delete(closer)); %#ok<NASGU>
start(closer); feval(app.PlanButton.ButtonPushedFcn,app.PlanButton,[]);
verifyFalse(t,isgraphics(app.Figure)); verifyFalse(t,isvalid(app.Timer));
end
