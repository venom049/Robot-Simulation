function tr=planTask(sc,m,cfg)
%PLANTASK Plan all events before playback. Never use a failed partial plan.
T=eye(4); T(1:3,1:3)=sc.R; T(1:3,4)=sc.home';
q=pallet.ik(T,m,m.seed);
tr=struct('t',[],'q',zeros(0,6),'qd',zeros(0,6),'qdd',zeros(0,6), ...
    'phase',strings(0,1),'held',[],'placed',[]);
arcCount=0; poseError=0; paths={};
srcClear=sc.sourceApproach(1,:); T(1:3,4)=srcClear';
q1=pallet.ik(T,m,q); piece=pallet.jointTrajectory(q,q1,4,cfg.dt,'quintic',m);
piece=retime(piece); append(piece,"PTP / 初始接近",0,0); q=q1;
for i=1:cfg.count
    pick=sc.sourceTCP(i,:); place=sc.targetTCP(i,:);
    srcClear=sc.sourceApproach(i,:); dstClear=[place(1:2) sc.safeZ];
    cp([srcClear;pick],"第 "+sc.sourceLayers(i)+" 层 / 正面取货 / "+i,0,i-1,0);
    dwell("吸附 / "+i,i,i-1);
    raised=pick+[0 0 sc.lift]; withdrawn=[sc.clearX pick(2) raised(3)];
    corridor=[sc.clearX pick(2) sc.safeZ];
    cp([pick;raised;withdrawn;corridor;sc.via;dstClear;place],"CP 搬运 / "+i,i,i-1,cfg.cornerRadius);
    dwell("释放 / "+i,0,i);
    if i<cfg.count
        next=sc.sourceApproach(i+1,:); nextHigh=[next(1:2) sc.safeZ];
        cp([place;dstClear;sc.via;nextHigh;next],"空载返回 / "+i,0,i,cfg.cornerRadius);
    else
        cp([place;dstClear;sc.via;sc.home],"完成 / 安全退回",0,i,cfg.cornerRadius);
    end
end
tr=pallet.cartesianState(tr,m);
tr.maxPoseError=poseError; tr.arcCount=arcCount; tr.paths=paths; tr.cfg=cfg;
tr.collisions=strings(0,1);
for k=1:numel(tr.t)
    hits=pallet.collisionCheck(tr.q(k,:),m,sc,tr.held(k),tr.placed(k));
    if ~isempty(hits)
        error('pallet:Collision','路径预检失败，t=%.2f s，%s：%s',tr.t(k),tr.phase(k),hits(1));
    end
end
tr.maxJointSpeedRatio=max(abs(tr.qd)./m.vmax,[],'all');
tr.maxJointAccelerationRatio=max(abs(tr.qdd)./m.amax,[],'all');
tr.duration=tr.t(end); tr.sampleCount=numel(tr.t);

    function cp(points,label,held,placed,radius)
        path=pallet.roundedPath(points,radius); paths{end+1}=path;
        arcCount=arcCount+path.arcCount;
        duration=max(.6,1.9*path.length/cfg.speed);
        n=max(ceil(duration/cfg.dt),ceil(path.length/.008))+1;
        part.t=linspace(0,duration,n)';
        % Add samples inside every arc and on both sides of curvature jumps.
        % Tiny arcs must not disappear between nominal time samples.
        distances=path.breaks;
        for segmentIndex=1:numel(path.segments)
            segment=path.segments(segmentIndex);
            if segment.kind=="arc"
                local=linspace(0,segment.length,max(3,ceil(segment.angle/.04)+1));
                edge=min(1e-7,segment.length/1000);
                distances=[distances,path.breaks(segmentIndex)+local, ...
                    path.breaks(segmentIndex)+edge,path.breaks(segmentIndex+1)-edge]; %#ok<AGROW>
            end
        end
        distances=unique(distances(:)); lo=zeros(size(distances)); hi=duration+lo;
        for iteration=1:52
            mid=(lo+hi)/2; progress=pallet.timeLaw(mid,duration,'scurve');
            below=path.length*progress<distances; lo(below)=mid(below); hi(~below)=mid(~below);
        end
        extra=(lo+hi)/2; extra(distances==0)=0; extra(distances==path.length)=duration;
        part.t=unique([part.t;extra]);
        part.t=part.t([true;diff(part.t)>1e-10]); n=numel(part.t);
        [s,sd,sdd]=pallet.timeLaw(part.t,duration,'scurve');
        [p,tangent,curvature]=pallet.evalPath(path,path.length*s); part.q=zeros(n,6);
        for k=1:n
            T(1:3,4)=p(k,:)'; nextq=pallet.ik(T,m,q);
            if norm(nextq-q,inf)>.45
                error('pallet:DiscontinuousIK','%s 的逆解出现分支跳变，请调整箱体尺寸、排列或安全高度。',label);
            end
            part.q(k,:)=nextq; q=nextq;
            poseError=max(poseError,norm(pallet.fk(q,m)-T,'fro'));
        end
        part.qd=zeros(n,6); part.qdd=zeros(n,6);
        for k=2:n-1
            velocity=tangent(k,:)'*(path.length*sd(k));
            acceleration=curvature(k,:)'*(path.length*sd(k))^2+tangent(k,:)'*(path.length*sdd(k));
            J=pallet.jacobian(part.q(k,:),m);
            if rcond(J)<1e-10
                error('pallet:PathSingularity','%s 接近运动学奇异点，请调整箱体布局。',label);
            end
            rate=J\[velocity;zeros(3,1)];
            epsilon=1e-5/max(1,norm(rate));
            Jdot=(pallet.jacobian(part.q(k,:)+epsilon*rate',m)- ...
                pallet.jacobian(part.q(k,:)-epsilon*rate',m))/(2*epsilon);
            accel=J\([acceleration;zeros(3,1)]-Jdot*rate);
            part.qd(k,:)=rate'; part.qdd(k,:)=accel';
        end
        part=retime(part); append(part,label,held,placed);
    end

    function dwell(label,held,placed)
        part.t=[0;.25]; part.q=[q;q]; part.qd=zeros(2,6); part.qdd=zeros(2,6);
        append(part,label,held,placed);
    end

    function append(part,label,held,placed)
        if isempty(tr.t), offset=0; ix=1:numel(part.t); else, offset=tr.t(end); ix=2:numel(part.t); end
        n=numel(ix); tr.t=[tr.t;offset+part.t(ix)]; tr.q=[tr.q;part.q(ix,:)];
        tr.qd=[tr.qd;part.qd(ix,:)]; tr.qdd=[tr.qdd;part.qdd(ix,:)];
        tr.phase=[tr.phase;repmat(label,n,1)]; tr.held=[tr.held;repmat(held,n,1)]; tr.placed=[tr.placed;repmat(placed,n,1)];
    end

    function part=retime(part)
        ratio=max([max(abs(part.qd)./m.vmax,[],'all'),sqrt(max(abs(part.qdd)./m.amax,[],'all'))]);
        factor=max(1,1.03*ratio);
        part.t=part.t*factor; part.qd=part.qd/factor; part.qdd=part.qdd/factor^2;
    end
end
