function tests=test_toolbox_task
tests=functiontests(localfunctions);
end

function testFullTaskAndCrossCheck(t)
m=pallet.toolboxModel(); cfg=pallet.defaultConfig(); sc=pallet.scene(cfg,m);
tr=pallet.planTask(sc,m,cfg);
verifyEqual(t,tr.placed(end),6); verifyEqual(t,tr.held(end),0);
verifyEqual(t,numel(unique(sc.sourceLayers)),3);
verifyGreaterThan(t,tr.arcCount,0); verifyEmpty(t,tr.collisions);
verifyLessThan(t,tr.maxPoseError,1e-7);
verifyLessThanOrEqual(t,tr.maxJointSpeedRatio,1.00001);
verifyLessThanOrEqual(t,tr.maxJointAccelerationRatio,1.00001);
report=pallet.verifyToolbox();
verifyTrue(t,report.passed);
verifyGreaterThan(t,report.sampleCount,50);
end

function testGuiSwitchAndFailureRecovery(t)
app=palletizer_gui('off'); clean=onCleanup(@()close(app.Figure)); %#ok<NASGU>
app.Backend.Value='toolbox'; feval(app.Backend.ValueChangedFcn,app.Backend,[]);
verifyEqual(t,app.State().backend,'toolbox'); verifyEqual(t,app.State().lastError,"");
feval(app.PlanButton.ButtonPushedFcn,app.PlanButton,[]);
st=app.State(); verifyEqual(t,st.lastError,""); verifyNotEmpty(t,st.plan);
app.Timeline.Value=st.plan.duration; feval(app.Timeline.ValueChangedFcn,app.Timeline,[]);
verifyEqual(t,app.State().placed,6);
feval(app.VerifyButton.ButtonPushedFcn,app.VerifyButton,[]);
verifyEqual(t,app.State().lastError,""); verifyTrue(t,app.State().verification.passed);
app.Backend.Value='self'; feval(app.Backend.ValueChangedFcn,app.Backend,[]);
verifyEqual(t,app.State().backend,'self'); verifyEmpty(t,app.State().plan);
verifyEqual(t,char(app.PlayButton.Enable),'off');
end
