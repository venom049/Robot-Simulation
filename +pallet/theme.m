function c=theme()
%THEME Shared colours for the factory console, workstation and exported plots.
c.steel=[196 206 212]/255; c.chalk=[237 241 243]/255;
c.ink=[32 45 55]/255; c.blue=[34 92 135]/255;
c.paper=[245 248 250]/255; c.rail=[216 226 232]/255;
c.line=[151 170 182]/255; c.muted=[62 83 101]/255;
c.slate=[62 82 98]/255; c.teal=[11 105 103]/255;
c.brick=[161 48 35]/255; c.ochre=[146 79 7]/255;
c.safety=[242 191 55]/255; c.track=[100 177 225]/255;
c.floor=[186 198 205]/255; c.rack=[23 71 108]/255;
c.trace=[0 98 183]/255; c.deck=[212 224 229]/255;
c.font='Microsoft YaHei'; c.display='Bahnschrift'; c.mono='Consolas';
c.series=[c.blue;c.ochre;c.teal;c.brick;.30 .34 .54;c.ink];
c.heightMap=interp1([0 .36 .74 1],[c.ink;c.blue;.21 .62 .68;c.safety],linspace(0,1,128));
end
