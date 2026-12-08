function tests=test_toolbox_layouts
tests=functiontests(localfunctions);
end

function testEightAndTwelveBoxLayouts(t)
% The same parameter presets already supported by the self-written GUI.
m=pallet.toolboxModel();
for count=[8 12]
    cfg=pallet.defaultConfig(); cfg.count=count; cfg.columns=count/4; cfg.rows=2;
    sc=pallet.scene(cfg,m); tr=pallet.planTask(sc,m,cfg);
    verifyEqual(t,tr.placed(end),count); verifyEqual(t,tr.held(end),0);
    verifyEmpty(t,tr.collisions);
    verifyLessThan(t,tr.maxPoseError,1e-7);
    verifyLessThanOrEqual(t,tr.maxJointSpeedRatio,1);
    verifyLessThanOrEqual(t,tr.maxJointAccelerationRatio,1);
end
end
