function c=theme()
%THEME Shared materials and typography for the console and exported figures.
c.sand=[216 190 145]/255; c.chalk=[234 229 216]/255;
c.ink=[41 45 48]/255; c.blue=[56 103 131]/255;
c.paper=[248 246 238]/255; c.rail=[230 209 173]/255;
c.line=[190 182 165]/255; c.muted=[79 84 83]/255;
c.slate=[64 73 79]/255; c.teal=[27 108 97]/255;
c.brick=[148 55 37]/255; c.ochre=[156 91 32]/255;
c.font='Microsoft YaHei'; c.display='Bahnschrift'; c.mono='Consolas';
c.series=[c.blue;c.ochre;c.teal;c.brick;.36 .31 .52;c.ink];
c.heightMap=interp1([0 .38 .72 1],[.13 .23 .31;c.blue;.35 .62 .59;.87 .61 .29],linspace(0,1,128));
end
