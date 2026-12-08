function [s,v,a,j] = timeLaw(t,T,method)
%TIMELAW Unit-displacement cubic, quintic, or seven-segment S-curve.
if ~isscalar(T)||~isfinite(T)||T<=0||any(~isfinite(t),'all')||any(t<0|t>T+1e-10,'all')
    error('pallet:InvalidTime','总时长必须为正，采样时间须在 [0,T] 内。');
end
t=t(:); u=t/T; method=lower(string(method));
switch method
    case "cubic"
        s=3*u.^2-2*u.^3; v=(6*u-6*u.^2)/T;
        a=(6-12*u)/T^2; j=-12*ones(size(t))/T^3;
    case "quintic"
        s=10*u.^3-15*u.^4+6*u.^5;
        v=(30*u.^2-60*u.^3+30*u.^4)/T;
        a=(60*u-180*u.^2+120*u.^3)/T^2;
        j=(60-360*u+360*u.^2)/T^3;
    case "scurve"
        durations=[1 1 1 2 1 1 1]/8; signs=[1 0 -1 0 -1 0 1];
        x=0; vel=0; acc=0;
        for k=1:7
            d=durations(k); g=signs(k);
            x=x+vel*d+acc*d^2/2+g*d^3/6;
            vel=vel+acc*d+g*d^2/2; acc=acc+g*d;
        end
        gain=1/x; x=0; vel=0; acc=0; start=0;
        s=zeros(size(u)); v=s; a=s; j=s;
        for k=1:7
            d=durations(k); g=gain*signs(k); mask=u>=start & u<=start+d+1e-12;
            tau=min(d,max(0,u(mask)-start));
            s(mask)=x+vel*tau+acc*tau.^2/2+g*tau.^3/6;
            v(mask)=(vel+acc*tau+g*tau.^2/2)/T;
            a(mask)=(acc+g*tau)/T^2; j(mask)=g/T^3;
            x=x+vel*d+acc*d^2/2+g*d^3/6;
            vel=vel+acc*d+g*d^2/2; acc=acc+g*d; start=start+d;
        end
        s(t==T)=1; v(t==T)=0; a(t==T)=0; j(t==T)=0;
    otherwise
        error('pallet:InvalidMethod','插补方法必须为 cubic、quintic 或 scurve。');
end
end
