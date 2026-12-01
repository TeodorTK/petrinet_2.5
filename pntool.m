function pntool
%PNTOOL  Porneste Petri Net Toolbox cu interfata moderna (PNTui).
%   Codul original al toolbox-ului este in pntool_core.p (nemodificat).
%   Interfata noua (tema deschisa, Undo/Redo, Roteste, Sterge, scurtaturi)
%   este in PNTui.m si poate fi dezactivata: pntool_core   (porneste varianta clasica).
here = fileparts(mfilename('fullpath'));
PNTui('prepare', here);
pntool_core;
PNTui('start');
end
