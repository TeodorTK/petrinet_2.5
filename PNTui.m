function varargout = PNTui(action, varargin)
%PNTUI  Interfata moderna pentru Petri Net Toolbox (strat peste codul original).
%
%   Acest fisier NU modifica logica toolbox-ului (fisierele .p). El doar:
%     - schimba aspectul ferestrei (tema deschisa, iconite, etichete in romana),
%     - adauga Undo/Redo, Sterge, Roteste si scurtaturi de tastatura,
%     - arata clar nodul de start al unui arc si permite anularea lui,
%     - evidentiaza obiectul selectat si tranzitiile validate (mod Explore).
%   Porneste automat din pntool.m. Compatibil MATLAB macOS / Windows / Linux.
%
%   Scurtaturi (mod Draw):  V selectare | P pozitie | T tranzitie | A arc |
%   E editare | J jeton | R roteste | Del sterge | +/- jetoane | Esc anuleaza |
%   Ctrl/Cmd+Z undo | Ctrl/Cmd+Shift+Z sau Ctrl+Y redo.

if nargin == 0, action = 'start'; end
if strcmpi(action, 'run'), uRun(varargin{1}); return; end    % erorile originale ajung neschimbate la utilizator
try
    switch lower(action)
        case 'prepare',    uPrepare(varargin{:});
        case 'start',      uStart();
        case 'tick',       uTick();
        case 'down',       uDown();
        case 'move',       uMove();
        case 'up',         uUp();
        case 'key',        uKey(varargin{1});
        case 'tool',       uTool(varargin{1});
        case 'selecttool', uSelectTool();
        case 'new',        uNew();
        case 'open',       uOpen();
        case 'close',      uClose();
        case 'save',       uSave(false);
        case 'saveas',     uSave(true);
        case 'undo',       uUndo();
        case 'redo',       uRedo();
        case 'rotate',     uRotate();
        case 'delete',     uDelete();
        case 'orient',     uOrient(varargin{1});
        case 'state',      varargout{1} = st();
        case 'shutdown',   uShutdown();
        otherwise,         error('PNTui:action', 'Actiune necunoscuta: %s', action);
    end
catch err
    uNote(err);
end
end

% =====================================================================
%  Stare, culori
% =====================================================================
function out = st(varargin)
persistent S
if isempty(S), S = uDefaults(); end
if nargin == 1, S = varargin{1}; end
out = S;
end

function S = uDefaults()
S = struct('fig', [], 'timer', [], 'skinned', false, 'h', struct(), 'lbl', [], 'msg', [], ...
    'sel', [], 'down', false, 'hist', {{}}, 'pos', 0, 'sig', '', 'cand', '', 'candN', 0, ...
    'dir', '', 'count', 0, 'flash', '', 'flashT', 0, 'userVert', false, 'orientSet', false, ...
    'errN', 0, 'busy', false, 'enKey', '', 'wKey', '', 'lastIcon', struct(), 'gone', 0, 'lastHint', '', 'big', []);
end

function C = uColors()
C.bg    = [0.965 0.973 0.984];   % #F6F8FB
C.card  = [1 1 1];
C.line  = [0.835 0.863 0.902];   % #D5DCE6
C.grid  = [0.910 0.929 0.953];   % #E8EDF3
C.txt   = [0.122 0.161 0.216];   % #1F2937
C.txt2  = [0.420 0.460 0.520];
C.acc   = [0.145 0.388 0.922];   % #2563EB
C.accbg = [0.859 0.918 0.996];
C.sel   = [0.961 0.620 0.043];   % #F59E0B
C.ok    = [0.086 0.639 0.290];   % #16A34A
C.err   = [0.863 0.149 0.149];   % #DC2626
end

function uNote(err)
S = st();
S.errN = S.errN + 1; st(S);
if S.errN <= 5
    fprintf(2, '[PNTui] %s\n', err.message);
    for k = 1:min(5, numel(err.stack)), fprintf(2, '    en %s (linia %d)\n', err.stack(k).name, err.stack(k).line); end
end
end
function n = uTop(err),  if isempty(err.stack), n = '?'; else, n = err.stack(1).name; end, end
function n = uLine(err), if isempty(err.stack), n = 0;   else, n = err.stack(1).line; end, end

function uRun(cmd)
% Ruleaza o comanda originala a toolbox-ului marcand interfata ocupata (tick-ul nu intervine).
S = st(); S.busy = true; st(S);
cleaner = onCleanup(@() uEndBusy()); %#ok<NASGU>
evalin('base', cmd);
end

% =====================================================================
%  Pornire / oprire
% =====================================================================
function uPrepare(here)
% Creeaza folderul de modele din Documents si copiaza modelele demo (o singura data).
try
    home = fullfile(char(java.lang.System.getProperty('user.home')), 'Documents', 'PetriNets');
    if ~isfolder(home), mkdir(home); end
    d = dir(fullfile(here, 'newnet', '*.xml'));
    for k = 1:numel(d)
        if ~isfile(fullfile(home, d(k).name))
            copyfile(fullfile(here, 'newnet', d(k).name), fullfile(home, d(k).name));
        end
    end
catch err
    uNote(err);
end
end

function fig = uMainFig()
fig = [];
f = findall(groot, 'Type', 'figure', 'Tag', '1');
for k = 1:numel(f)
    if strncmp(f(k).Name, 'Petri Net Toolbox', 17) && strcmp(f(k).MenuBar, 'none')
        fig = f(k); return;
    end
end
end

function uStart()
fig = uMainFig();
if isempty(fig), return; end
S0 = st();
if ~isempty(S0.timer)
    try, stop(S0.timer); delete(S0.timer); catch, end %#ok<CTCH>
end
try                                              % timere ramase dupa 'clear all'
    old = timerfindall('Name', 'PNTui');
    if ~isempty(old), stop(old); delete(old); end
catch, end %#ok<CTCH>
S = uDefaults(); S.fig = fig; S.dir = tempname; mkdir(S.dir);
S.timer = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.25, 'BusyMode', 'drop', ...
    'Name', 'PNTui', 'TimerFcn', @(~, ~) PNTui('tick'));
st(S);
uTick();
start(st().timer);
end

function uShutdown()
S = st();
try
    if ~isempty(S.timer) && isvalid(S.timer), stop(S.timer); delete(S.timer); end
catch, end %#ok<CTCH>
try
    if ~isempty(S.dir) && isfolder(S.dir), rmdir(S.dir, 's'); end
catch, end %#ok<CTCH>
st(uDefaults());
end

% =====================================================================
%  Tick periodic
% =====================================================================
function uTick()
S = st(); fig = uMainFig();
if isempty(fig)
    S.gone = S.gone + 1; st(S);
    if S.gone >= 12, uShutdown(); end      % fereastra principala a disparut (~3 s): oprim stratul
    return;
end
if S.gone ~= 0, S.gone = 0; st(S); end
if ~isequal(fig, S.fig)
    uStart(); return;
end
if S.busy, return; end
if S.skinned && ~(isfield(S.h, 'mode') && isgraphics(S.h.mode) && isgraphics(S.h.place) && isgraphics(S.h.save))
    S.skinned = false; st(S);               % toolbox-ul a recreat controalele: re-aplicam aspectul
end
if ~S.skinned, uSkin(fig); end
if ~st().skinned, return; end
uRewire(fig);
uHomeFolder();
uSync(fig);
if uModelOpen()
    try
        uModelTick(fig);
    catch err                                    % stari tranzitorii (ex. model in curs de incarcare): ignoram
        S = st(); S.errN = S.errN + 1; S.lastErr = err.message; st(S);
    end
end
uDialogs(fig);
end

function uHomeFolder()
% Folderul implicit de modele (din instalarea toolbox-ului) se inlocuieste cu Documents/PetriNets.
global PNTvar
try
    home = fullfile(char(java.lang.System.getProperty('user.home')), 'Documents', 'PetriNets');
    if ~isfolder(home), return; end
    for k = 1:numel(PNTvar)
        if isfield(PNTvar, 'home_project') && isfield(PNTvar, 'home_install')
            dflt = fullfile(PNTvar(k).home_install, 'newnet');
            if strcmp(strrep(PNTvar(k).home_project, '\', '/'), strrep(dflt, '\', '/'))
                PNTvar(k).home_project = home;
            end
        end
    end
catch
end
end

function tf = uModelOpen()
global PNTvar PNTmodel
tf = false;
try
    S = st();
    tf = isfield(S.h, 'save') && isgraphics(S.h.save) && strcmp(S.h.save.Visible, 'on') ...
        && ~isempty(PNTvar) && ~isempty(PNTmodel) && PNTmodel >= 1 && PNTmodel <= numel(PNTvar) ...
        && isgraphics(PNTvar(PNTmodel).main) && isgraphics(PNTvar(PNTmodel).axes);
catch, end %#ok<CTCH>
end

% =====================================================================
%  Aspect: tema, aranjare, iconite
% =====================================================================
function uSkin(fig)
C = uColors(); S = st();
fig.Color = C.bg;
old = findall(fig, 'Tag', 'PNTui_ctl'); if ~isempty(old), delete(old); end
S.lastIcon = struct(); S.sel = []; st(S);
ctl = findall(fig, 'Type', 'uicontrol');
B = struct();
for k = 1:numel(ctl)
    c = ctl(k);
    switch c.Tooltip
        case 'Edit Objects',     B.edit = c;
        case 'Add Place',        B.place = c;
        case 'Add Transition',   B.trans = c;
        case 'Add Arc',          B.arc = c;
        case 'Add Token',        B.token = c;
        case 'Draw / Explore',   B.mode = c;
        case 'Reset',            B.reset = c;
        case 'Step',             B.step = c;
        case 'Run Slow',        B.slow = c;
        case 'Run Fast',         B.fast = c;
        case 'Scope',            B.scope = c;
        case 'Diary',            B.diary = c;
        case 'Continuous PN',    B.cont = c;
        case 'New Model',        B.new = c;
        case 'Open Model',       B.open = c;
        case 'Save Model',       B.save = c;
        case 'Zoom In',          B.zin = c;
        case 'Zoom Out',         B.zout = c;
        case 'Grid',             B.grid = c;
    end
end
need = {'edit','place','trans','arc','token','mode','save','new','open','zin','zout','grid'};
for k = 1:numel(need)
    if ~isfield(B, need{k}), return; end    % interfata inca neinitializata complet
end

% -- text-uri: fundal, culori; benzi de contur
for k = 1:numel(ctl)
    c = ctl(k);
    if strcmp(c.Style, 'text')
        p = c.Position;
        if isequal(c.BackgroundColor, [0 0 0])          % benzile negre de contur
            c.BackgroundColor = C.line;
            if p(3) > p(4), c.Position = [p(1) p(2)+0.0015 p(3) 0.002];
            else,           c.Position = [p(1)+0.0015 p(2) 0.002 p(4)]; end
        elseif p(1) < 0.19 && p(2) < 0.135                % panoul de stare
            c.BackgroundColor = C.card; c.ForegroundColor = C.txt;
        else
            c.BackgroundColor = C.bg; c.ForegroundColor = C.txt;
        end
    elseif strcmp(c.Style, 'edit') && c.Position(3) > 0.15 && c.Position(2) < 0.05   % panoul de stare (fundal)
        c.BackgroundColor = C.card; c.Enable = 'inactive';
    end
end
ax = findall(fig, 'Type', 'axes');
for k = 1:numel(ax), ax(k).Color = C.card; end

% -- mesaje: caseta de indicii + mesajul mare
msg = []; big = [];
for k = 1:numel(ctl)
    c = ctl(k);
    if strcmp(c.Style, 'text') && abs(c.Position(3) - 0.75) < 1e-6 && c.Position(1) == 0, msg = c; end
    if strcmp(c.Style, 'text') && abs(c.Position(3) - 0.45) < 1e-6 && abs(c.Position(1) - 0.5) < 1e-6, big = c; end
end
if ~isempty(msg)
    msg.Position = [0.46 0.938 0.31 0.045]; msg.FontSize = 9; msg.FontWeight = 'bold';
    msg.ForegroundColor = C.acc; msg.HorizontalAlignment = 'left';
end
if ~isempty(big), big.Position = [0.78 0.938 0.21 0.045]; end

% -- bara de sus
topRoles = {'new','open','save','undo','redo','zin','zout','grid'};
offs = [0 1 2 3.3 4.3 5.6 6.6 7.6];
w = 0.040; gap = 0.006;
mk = @(tip, arg) uicontrol(fig, 'Style', 'pushbutton', 'Units', 'normalized', 'Tooltip', tip, ...
    'BackgroundColor', C.card, 'Visible', 'off', 'Tag', 'PNTui_ctl', 'Callback', @(~, ~) PNTui(arg));
if ~isfield(B, 'undo')
    B.undo = mk('Anulează (Ctrl/Cmd+Z)', 'undo');
    B.redo = mk('Refă (Ctrl/Cmd+Shift+Z)', 'redo');
    B.select = mk('Selectare / mutare (V)', 'selecttool');
    B.rotate = mk('Rotește tranziția selectată (R)', 'rotate');
    B.del = mk('Șterge obiectul selectat (Del)', 'delete');
end
for k = 1:numel(topRoles)
    h = B.(topRoles{k});
    h.Units = 'normalized'; h.Position = [0.008 + offs(k)*(w+gap), 0.940, w, 0.040];
end

% -- paleta din stanga (2 coloane)
x0 = 0.006; cw = 0.088; cg = 0.006; bh = 0.052; pitch = 0.082; top = 0.935;
slot = @(col, row) [x0 + (col-1)*(cw+cg), top - bh - (row-1)*pitch, cw, bh];
drawSet = {'select',1,1; 'edit',2,1; 'place',1,2; 'trans',2,2; 'arc',1,3; 'token',2,3; 'rotate',1,4; 'del',2,4};
simSet  = {'reset',1,1; 'step',2,1; 'slow',1,2; 'fast',2,2; 'scope',1,3; 'diary',2,3; 'cont',1,4};
labels = containers.Map( ...
    {'select','edit','place','trans','arc','token','rotate','del','reset','step','slow','fast','scope','diary','cont'}, ...
    {'Selectare','Editare','Poziție','Tranziție','Arc','Jeton','Rotește','Șterge','Resetare','Pas','Lent','Rapid','Scope','Jurnal','Continuu'});
tips = containers.Map( ...
    {'select','edit','place','trans','arc','token','rotate','del','reset','step','slow','fast','scope','diary','cont'}, ...
    {'Selectare / mutare (V)','Editare proprietăți (E)','Adaugă poziție (P)','Adaugă tranziție (T)', ...
     'Adaugă arc (A)','Adaugă jeton (J)','Rotește tranziția selectată (R)','Șterge obiectul selectat (Del)', ...
     'Resetare simulare','Un pas de simulare','Rulare lentă (cu animație)','Rulare rapidă','Scope (grafic)','Jurnal (Diary)','Rețea continuă'});
lbl = struct();
allSets = [drawSet; simSet];
for k = 1:size(allSets, 1)
    r = allSets{k,1};
    if ~isfield(B, r), continue; end
    h = B.(r); p = slot(allSets{k,2}, allSets{k,3});
    h.Units = 'normalized'; h.Position = p; h.Tooltip = tips(r);
    h.BackgroundColor = C.card; h.ForegroundColor = C.txt; h.FontSize = 8;
    lbl.(r) = uicontrol(fig, 'Style', 'text', 'Units', 'normalized', 'String', labels(r), 'FontSize', 8, ...
        'Position', [p(1)-0.003, p(2)-0.024, p(3)+0.006, 0.021], 'BackgroundColor', C.bg, ...
        'ForegroundColor', C.txt2, 'HorizontalAlignment', 'center', 'Visible', h.Visible, 'Tag', 'PNTui_ctl');
end
B.mode.Position = [0.006 0.50 0.182 0.060];
B.mode.BackgroundColor = C.card; B.mode.FontSize = 10; B.mode.FontWeight = 'bold'; B.mode.Tooltip = 'Mod Desenare / Explorare';
lbl.mode = uicontrol(fig, 'Style', 'text', 'Units', 'normalized', 'String', 'Mod de lucru', 'FontSize', 8, ...
    'Position', [0.006 0.563 0.182 0.021], 'BackgroundColor', C.bg, 'ForegroundColor', C.txt2, 'Tag', 'PNTui_ctl');
tipTop = {'Model nou','Deschide model','Salvează model','','','Mărește','Micșorează','Afișează / ascunde grila'};
for k = 1:numel(topRoles)
    if ~isempty(tipTop{k}), B.(topRoles{k}).Tooltip = tipTop{k}; end
    B.(topRoles{k}).BackgroundColor = C.card;
end
for nm = {'scope','diary'}
    if isfield(B, nm{1}), B.(nm{1}).String = ''; end
end

S.h = B; S.lbl = lbl; S.msg = msg; S.big = big; S.skinned = true; st(S);
uTranslateMenus(fig);
set(fig, 'WindowKeyPressFcn', @(~, e) PNTui('key', e));
uIcons(true);
end

function uTranslateMenus(fig)
T = { ...
 'File','Fișier'; 'Modeling','Modelare'; 'View','Vizualizare'; 'Properties','Proprietăți'; 'Simulation','Simulare'; ...
 'Performance','Performanță'; 'Design','Proiectare'; 'Help','Ajutor'; ...
 'New Model','Model nou'; 'Open Model','Deschide model'; 'Import Model','Importă model'; 'Close Model','Închide model'; ...
 'Save Model','Salvează model'; 'Save Model As ...','Salvează model ca...'; 'Save Model As Image','Salvează ca imagine'; ...
 'Save Inverse Net ...','Salvează rețeaua inversă...'; 'Save Dual Net ...','Salvează rețeaua duală...'; ...
 'Convert','Convertește'; 'Print Model','Tipărește model'; 'Exit PNToolbox','Ieșire din PNToolbox'; ...
 'Add Place','Adaugă poziție'; 'Add Transition','Adaugă tranziție'; 'Add Arc','Adaugă arc'; 'Add Token','Adaugă jeton'; ...
 'Transitions Representation: Horizontal','Tranziții noi: orizontale'; 'Transitions Representation: Vertical','Tranziții noi: verticale'; ...
 'Edit Objects','Editează obiecte'; 'Resolution for Conflicting Transitions','Rezolvarea conflictelor'; ...
 'Zoom In','Mărește'; 'Zoom Out','Micșorează'; 'Show Grid','Afișează grila'; 'Arc Weights','Ponderile arcelor'; ...
 'Incidence Matrix','Matricea de incidență'; 'Topology','Topologie'; 'Net class','Clasa rețelei'; 'Traps','Capcane'; 'Siphons','Sifoane'; ...
 'Behavioral','Comportamentale'; 'Liveness','Vivacitate'; 'Coverability Tree','Arbore de acoperire'; ...
 'Graphic Mode','Mod grafic'; 'Text Mode','Mod text'; 'Structural','Structurale'; 'Boundedness','Mărginire'; ...
 'Conservativeness','Conservativitate'; 'Repetitiveness','Repetitivitate'; 'Consistency','Consistență'; ...
 'Enabling Bound','Limită de validare'; 'Invariants','Invarianți'; 'P-Invariants','P-invarianți'; 'T-Invariants','T-invarianți'; ...
 'Step','Pas'; 'Run Slow','Rulare lentă'; 'Run Fast','Rulare rapidă'; 'Breakpoint','Punct de oprire'; ...
 'Number of events','Număr de evenimente'; 'Simulation time','Timp de simulare'; 'Firings for transition','Executări ale tranziției'; ...
 'Tokens arrived in place','Jetoane sosite în poziție'; 'Reset','Resetare'; 'Keep Time','Păstrează timpii'; ...
 'Stop Keeping','Oprește păstrarea'; 'Fitting Tool','Instrument de potrivire'; 'Log File','Fișier jurnal'; ...
 'View History','Vezi istoricul'; 'Preferences','Preferințe'; ...
 'Place Indices','Indicii pozițiilor'; 'Transition Indices','Indicii tranzițiilor'; 'Save Indices','Salvează indicii'; ...
 'Minimum Cycle Time','Timp minim de ciclu'; ...
 'About Petri Net Toolbox','Despre Petri Net Toolbox'; 'Demos','Demo-uri'; 'Contents and Index','Cuprins și index'};
m = containers.Map(T(:,1), T(:,2));
items = findall(fig, 'Type', 'uimenu');
for k = 1:numel(items)
    raw = items(k).Text; key = strtrim(strrep(raw, '&', ''));
    if isKey(m, key), items(k).Text = ['&' m(key)]; end
end
end

function uRewire(fig)
if ischar(fig.WindowButtonDownFcn) && strcmp(strtrim(fig.WindowButtonDownFcn), 'PNToptions(32)')
    fig.WindowButtonDownFcn = @(~, ~) PNTui('down');
end
if ischar(fig.WindowButtonMotionFcn) && strcmp(strtrim(fig.WindowButtonMotionFcn), 'PNToptions(50)')
    fig.WindowButtonMotionFcn = @(~, ~) PNTui('move');
end
if ischar(fig.WindowButtonUpFcn) && strcmp(strtrim(fig.WindowButtonUpFcn), 'PNToptions(51)')
    fig.WindowButtonUpFcn = @(~, ~) PNTui('up');
end
if isempty(fig.WindowKeyPressFcn)
    fig.WindowKeyPressFcn = @(~, e) PNTui('key', e);
end
items = [findall(fig, 'Type', 'uicontrol'); findall(fig, 'Type', 'uimenu')];
for k = 1:numel(items)
    h = items(k);
    if strcmp(h.Type, 'uimenu'), prop = 'MenuSelectedFcn'; else, prop = 'Callback'; end
    cb = h.(prop);
    if ~ischar(cb), continue; end
    cb = strtrim(cb);
    tok = regexp(cb, '^PNToptions\((27|28|29|30|31)\);?$', 'tokens', 'once');
    if ~isempty(tok)
        code = str2double(tok{1}); h.(prop) = @(~, ~) PNTui('tool', code); continue;
    end
    switch cb
        case {'PNTnew', 'PNTnew;'},   h.(prop) = @(~, ~) PNTui('new');
        case 'PNTopen',               h.(prop) = @(~, ~) PNTui('open');
        case {'PNToptions(73)', 'PNToptions(73);'}, h.(prop) = @(~, ~) PNTui('save');
        case 'PNTsave',               h.(prop) = @(~, ~) PNTui('saveas');
        case {'PNToptions(72)', 'PNToptions(72);'}, h.(prop) = @(~, ~) PNTui('close');
        case 'PNTtransRepres(''horiz'')', h.(prop) = @(~, ~) PNTui('orient', 'horiz');
        case 'PNTtransRepres(''vert'')',  h.(prop) = @(~, ~) PNTui('orient', 'vert');
        otherwise
            if strncmp(cb, 'PNT', 3) && ~strncmp(cb, 'PNToptions(75)', 14)
                cmd = cb; h.(prop) = @(~, ~) PNTui('run', cmd);
            end
    end
end
end

function uSync(fig)
C = uColors(); S = st(); B = S.h;
if ~isfield(B, 'place') || ~isgraphics(B.place), return; end
explore = B.mode.Value == 1;
vis = B.place.Visible;
for nm = {'select', 'rotate', 'del'}
    if isgraphics(B.(nm{1})), B.(nm{1}).Visible = vis; end
end
for nm = {'undo', 'redo'}
    if isgraphics(B.(nm{1}))
        B.(nm{1}).Visible = B.save.Visible;
    end
end
f = fieldnames(S.lbl);
for k = 1:numel(f)
    r = f{k};
    if ~isgraphics(S.lbl.(r)), continue; end
    if strcmp(r, 'mode'), S.lbl.(r).Visible = B.mode.Visible; continue; end
    if isfield(B, r) && isgraphics(B.(r)) && ~strcmp(S.lbl.(r).Visible, B.(r).Visible)
        S.lbl.(r).Visible = B.(r).Visible;
    end
end
if ~isempty(S.big) && isgraphics(S.big)        % mesajul original (14pt) doar in Explore; in Draw il inlocuieste indiciul
    if explore, S.big.Visible = 'on'; else, S.big.Visible = 'off'; end
end
if explore, B.mode.BackgroundColor = C.accbg; B.mode.ForegroundColor = C.acc;
else,       B.mode.BackgroundColor = C.card;  B.mode.ForegroundColor = C.txt; end
uIcons(false);
end

function uIcons(force)
C = uColors(); S = st(); B = S.h;
toggles = {'edit','place','trans','arc','token','scope','diary','slow'};
iconOf = struct('select','select','edit','edit','place','place','trans','trans','arc','arc','token','token', ...
    'rotate','rotate','del','trash','reset','reset','step','step','slow','play','fast','fast','scope','scope', ...
    'diary','diary','new','new','open','open','save','save','undo','undo','redo','redo','zin','zoomin', ...
    'zout','zoomout','grid','grid');
f = fieldnames(iconOf);
noneActive = true;
for nm = {'edit','place','trans','arc','token'}
    if isfield(B, nm{1}) && isgraphics(B.(nm{1})) && B.(nm{1}).Value == 1, noneActive = false; end
end
for k = 1:numel(f)
    r = f{k};
    if ~isfield(B, r) || ~isgraphics(B.(r)), continue; end
    h = B.(r);
    active = any(strcmp(r, toggles)) && h.Value == 1;
    if strcmp(r, 'select'), active = noneActive; end
    key = sprintf('%s_%d', r, active);
    if ~force && isfield(S.lastIcon, r) && strcmp(S.lastIcon.(r), key), continue; end
    if active, h.BackgroundColor = C.accbg; else, h.BackgroundColor = C.card; end
    h.CData = uIconData(iconOf.(r), active);
    S.lastIcon.(r) = key;
end
st(S);
end

function rgb = uIconData(name, active)
persistent cache
C = uColors();
if isempty(cache), cache = containers.Map(); end
key = sprintf('%s_%d', name, active);
if isKey(cache, key), rgb = cache(key); return; end
if active, fg = C.acc; bg = C.accbg; else, fg = C.txt; bg = C.card; end
N = 128; [X, Y] = meshgrid(((1:N) - 0.5)/N); Y = 1 - Y;
m = false(N);
    function seg(ax, ay, bx, by, w)
        dx = bx-ax; dy = by-ay; t = ((X-ax)*dx + (Y-ay)*dy) / (dx^2 + dy^2); t = min(max(t, 0), 1);
        m = m | (hypot(X-(ax+t*dx), Y-(ay+t*dy)) <= w/2);
    end
    function ring(cx, cy, r, w), m = m | (abs(hypot(X-cx, Y-cy) - r) <= w/2); end
    function disc(cx, cy, r), m = m | (hypot(X-cx, Y-cy) <= r); end
    function poly(xs, ys), m = m | inpolygon(X, Y, xs, ys); end
    function rect(x0, y0, x1, y1), m = m | (X >= x0 & X <= x1 & Y >= y0 & Y <= y1); end
    function cut(x0, y0, x1, y1), m = m & ~(X >= x0 & X <= x1 & Y >= y0 & Y <= y1); end
    function arcr(cx, cy, r, w, a1, a2)
        ang = mod(atan2d(Y-cy, X-cx), 360);
        inr = ang >= a1 & ang <= a2;
        m = m | (inr & abs(hypot(X-cx, Y-cy) - r) <= w/2);
    end
switch name
    case 'select',  poly([.30 .30 .45 .56 .66 .55 .74], [.86 .18 .33 .12 .17 .40 .40]);
    case 'edit',    seg(.28, .28, .70, .70, .13); poly([.17 .24 .39], [.17 .40 .26]); seg(.60, .80, .80, .60, .10);
    case 'place',   ring(.5, .5, .29, .08);
    case 'trans',   rect(.16, .43, .84, .57);
    case 'arc',     seg(.18, .22, .68, .72, .07); poly([.84 .64 .76], [.84 .78 .66]);
    case 'token',   ring(.5, .5, .31, .07); disc(.5, .5, .11);
    case 'rotate',  arcr(.5, .5, .27, .08, 60, 360); poly([.77 .62 .91], [.50 .66 .66]);
    case 'trash',   rect(.28, .16, .72, .66); rect(.20, .70, .80, .78); rect(.40, .78, .60, .86);
                    cut(.40, .26, .45, .58); cut(.55, .26, .60, .58);
    case 'undo',    arcr(.5, .40, .27, .08, 0, 180); poly([.23 .12 .35], [.28 .44 .44]);
    case 'redo',    arcr(.5, .40, .27, .08, 0, 180); poly([.77 .65 .88], [.28 .44 .44]);
    case 'new',     rect(.26, .14, .74, .86); cut(.32, .20, .68, .80); seg(.5, .36, .5, .64, .06); seg(.36, .5, .64, .5, .06);
    case 'open',    rect(.14, .26, .86, .68); rect(.14, .68, .42, .77);
    case 'save',    rect(.20, .20, .80, .80); cut(.26, .26, .74, .74); rect(.32, .48, .68, .74); rect(.36, .26, .64, .40);
    case 'zoomin',  ring(.43, .57, .24, .07); seg(.61, .39, .82, .18, .10); seg(.43, .47, .43, .67, .05); seg(.33, .57, .53, .57, .05);
    case 'zoomout', ring(.43, .57, .24, .07); seg(.61, .39, .82, .18, .10); seg(.33, .57, .53, .57, .05);
    case 'grid',    for v = [.30 .50 .70], seg(v, .18, v, .82, .04); seg(.18, v, .82, v, .04); end
    case 'reset',   arcr(.5, .5, .27, .08, 0, 300); poly([.23 .38 .09], [.50 .66 .66]);
    case 'step',    rect(.18, .24, .27, .76); poly([.36 .36 .82], [.24 .76 .50]);
    case 'play',    poly([.30 .30 .80], [.20 .80 .50]);
    case 'fast',    poly([.14 .14 .50], [.26 .74 .50]); poly([.50 .50 .86], [.26 .74 .50]);
    case 'scope',   seg(.14, .5, .30, .5, .06); seg(.30, .5, .40, .78, .06); seg(.40, .78, .56, .22, .06); seg(.56, .22, .66, .5, .06); seg(.66, .5, .86, .5, .06);
    case 'diary',   rect(.24, .14, .76, .86); cut(.30, .20, .70, .80); seg(.38, .66, .62, .66, .05); seg(.38, .50, .62, .50, .05); seg(.38, .34, .56, .34, .05);
end
a = squeeze(mean(mean(reshape(double(m), 4, 32, 4, 32), 1), 3));
rgb = zeros(32, 32, 3);
for c = 1:3
    ch = bg(c)*(1 - a) + fg(c)*a; ch(a < 0.02) = NaN;     % NaN = transparent (se vede culoarea butonului)
    rgb(:, :, c) = ch;
end
cache(key) = rgb;
end

function uDialogs(fig)
C = uColors();
figs = findall(groot, 'Type', 'figure');
for k = 1:numel(figs)
    f = figs(k);
    if f == fig || isappdata(f, 'PNTui_themed'), continue; end
    setappdata(f, 'PNTui_themed', true);
    try
        f.Color = C.bg;
        u = findall(f, 'Type', 'uicontrol');
        for j = 1:numel(u)
            switch u(j).Style
                case {'text', 'checkbox', 'radiobutton', 'frame'}
                    u(j).BackgroundColor = C.bg; u(j).ForegroundColor = C.txt;
                case {'edit', 'popupmenu', 'listbox'}
                    u(j).BackgroundColor = C.card; u(j).ForegroundColor = C.txt;
            end
        end
    catch, end %#ok<CTCH>
end
end

% =====================================================================
%  Model: acces, semnatura, instantanee, undo/redo
% =====================================================================
function c = uCounts()
global PNTvar PNTmodel
V = PNTvar(PNTmodel); c = [V.nplaces V.ntrans V.narcs];
end

function s = uSig()
global PNTvar PNTmodel
V = PNTvar(PNTmodel); parts = {};
for k = 1:min(V.nplaces, numel(V.places))
    q = struct(V.places(k));
    parts{end+1} = sprintf('p|%s|%s|%s|%s|%s', q.id, mat2str(q.value), num2str(q.mark), num2str(q.capac), q.label); %#ok<AGROW>
end
for k = 1:min(V.ntrans, numel(V.trans))
    q = struct(V.trans(k));
    parts{end+1} = sprintf('t|%s|%s|%s|%s', q.id, mat2str(q.value), num2str(get(V.trans(k), 'Representation')), q.label); %#ok<AGROW>
end
for k = 1:min(V.narcs, numel(V.arcs))
    q = struct(V.arcs(k));
    parts{end+1} = sprintf('a|%s|%s|%s|%s|%s|%s', q.id, q.placeID, q.transitionID, num2str(q.style), num2str(q.type), num2str(get(V.arcs(k), 'Weight'))); %#ok<AGROW>
end
s = strjoin(parts, ';');
end

function f = uSnapshot()
% salveaza modelul curent fara dialog si fara a modifica numele/starea curenta
global PNTvar PNTmodel
S = st(); S.count = S.count + 1; name = sprintf('s%04d.xml', S.count); st(S);
V = PNTvar(PNTmodel); keepName = V.file_name; keepHome = V.home_project; keepSave = V.need_save;
PNTvar(PNTmodel).file_name = name; PNTvar(PNTmodel).home_project = S.dir;
try
    PNToptions(73);
catch err
    PNTvar(PNTmodel).file_name = keepName; PNTvar(PNTmodel).home_project = keepHome; PNTvar(PNTmodel).need_save = keepSave;
    rethrow(err);
end
PNTvar(PNTmodel).file_name = keepName; PNTvar(PNTmodel).home_project = keepHome; PNTvar(PNTmodel).need_save = keepSave;
uSetModelNameText(keepName);
f = fullfile(S.dir, name);
if ~isfile(f)           % macOS/Linux: PNT scrie un fisier cu '\' in nume, in folderul parinte
    [par, leaf] = fileparts(S.dir);
    stray = fullfile(par, [leaf '\' name]);
    if isfile(stray), movefile(stray, f); end
end
if ~isfile(f), error('PNTui:snapshot', 'Nu am putut crea instantaneul modelului.'); end
end

function uSetModelNameText(name)
S = st(); fig = S.fig;
t = findall(fig, 'Type', 'uicontrol', 'Style', 'text');
for k = 1:numel(t)
    p = t(k).Position;
    if abs(p(1) - 0.06) < 1e-6 && abs(p(2) - 0.03) < 1e-6, t(k).String = name; end
end
end

function uResetHistory()
S = st(); S.hist = {}; S.pos = 0; S.sig = ''; S.cand = ''; S.candN = 0; S.sel = []; S.orientSet = false;
S.enKey = ''; S.wKey = ''; st(S);
end

function uHistoryTick()
S = st();
if S.busy, return; end
cur = uSig();
if uDialogOpen(), return; end
if S.pos == 0
    if S.down, return; end
    if strcmp(cur, S.cand), S.candN = S.candN + 1; else, S.cand = cur; S.candN = 1; end
    if S.candN >= 3
        f = uSnapshot(); S = st(); S.hist = {f}; S.pos = 1; S.sig = cur; S.cand = ''; S.candN = 0; st(S);
    else
        st(S);
    end
    return;
end
if strcmp(cur, S.sig), S.cand = ''; S.candN = 0; st(S); return; end
if strcmp(cur, S.cand), S.candN = S.candN + 1; else, S.cand = cur; S.candN = 1; end
if S.candN >= 2 && ~S.down
    f = uSnapshot(); S = st();
    S.hist = [S.hist(1:S.pos), {f}]; S.pos = S.pos + 1; S.sig = cur; S.cand = ''; S.candN = 0; st(S);
else
    st(S);
end
end

function tf = uDialogOpen()
% true daca e deschis un dialog al toolbox-ului (Edit..., alegerea tipului de model)
S = st(); tf = false;
f = findall(groot, 'Type', 'figure');
for k = 1:numel(f)
    if f(k) == S.fig, continue; end
    if strncmp(f(k).Name, 'Edit', 4) || (isempty(f(k).Tag) && strncmp(f(k).Name, 'Petri Net Toolbox', 17)), tf = true; return; end
end
end

function uRestore(file)
global PNTvar PNTmodel
S = st(); S.busy = true; st(S);
cleaner = onCleanup(@() uEndBusy()); %#ok<NASGU>
V = PNTvar(PNTmodel); keepName = V.file_name; keepHome = V.home_project;
PNTvar(PNTmodel).need_save = 0;
PNTopen(file);
PNTvar(PNTmodel).file_name = keepName; PNTvar(PNTmodel).home_project = keepHome; PNTvar(PNTmodel).need_save = 1;
uSetModelNameText(keepName);
S = st(); S.sig = uSig(); S.cand = ''; S.candN = 0; st(S);
end
function uEndBusy(), S = st(); S.busy = false; st(S); end

function uUndo()
S = st();
if ~uModelOpen() || S.pos <= 1, uFlash('Nu mai este nimic de anulat.', 2); return; end
S.pos = S.pos - 1; S.sel = []; st(S);
uRestore(S.hist{S.pos}); uFlash('Anulat (Undo).', 2);
end

function uRedo()
S = st();
if ~uModelOpen() || S.pos >= numel(S.hist), uFlash('Nu mai este nimic de refăcut.', 2); return; end
S.pos = S.pos + 1; S.sel = []; st(S);
uRestore(S.hist{S.pos}); uFlash('Refăcut (Redo).', 2);
end

function uFlash(txt, secs)
S = st(); S.flash = txt; S.flashT = now + secs/86400; st(S);
end

% =====================================================================
%  Fisiere: new / open / close / save (+ corectia caii pe macOS)
% =====================================================================
function uNew()
uSetBusy(true); c = onCleanup(@() uSetBusy(false)); %#ok<NASGU>
PNTnew; uResetHistory();
end
function uOpen()
uSetBusy(true); c = onCleanup(@() uSetBusy(false)); %#ok<NASGU>
PNTopen; uResetHistory();
end
function uClose()
uSetBusy(true); c = onCleanup(@() uSetBusy(false)); %#ok<NASGU>
PNToptions(72); uResetHistory();
end
function uSave(asNew)
uSetBusy(true); c = onCleanup(@() uSetBusy(false)); %#ok<NASGU>
if asNew, PNTsave; else, PNToptions(73); end
uFixStray();
end
function uSetBusy(v), S = st(); S.busy = v; st(S); end

function uFixStray()
global PNTvar PNTmodel
try
    home = PNTvar(PNTmodel).home_project;
    while numel(home) > 1 && any(home(end) == '/\'), home(end) = []; end
    [par, leaf] = fileparts(home);
    if ~isfolder(home), mkdir(home); end
    d = dir(par); pre = [leaf '\'];
    for k = 1:numel(d)
        if ~d(k).isdir && strncmp(d(k).name, pre, numel(pre))
            movefile(fullfile(par, d(k).name), fullfile(home, d(k).name(numel(pre)+1:end)));
        end
    end
catch err
    uNote(err);
end
end

function uDefaultOrient()
uSetBusy(true); c = onCleanup(@() uSetBusy(false)); %#ok<NASGU>
S = st();
if ~S.userVert, try, PNTtransRepres('horiz'); catch, end, end %#ok<CTCH>
S = st(); S.orientSet = true; st(S);
end
function uOrient(which)
S = st(); S.userVert = strcmp(which, 'vert'); S.orientSet = true; st(S);
PNTtransRepres(which);
end

% =====================================================================
%  Instrumente, mouse, tastatura
% =====================================================================
function code = uActiveCode()
S = st(); B = S.h; code = 0;
roles = {'place', 27; 'trans', 28; 'arc', 29; 'edit', 30; 'token', 31};
for k = 1:size(roles, 1)
    if isfield(B, roles{k,1}) && isgraphics(B.(roles{k,1})) && B.(roles{k,1}).Value == 1, code = roles{k,2}; return; end
end
end

function h = uToolHandle(code)
S = st(); B = S.h;
roles = containers.Map({'27','28','29','30','31'}, {'place','trans','arc','edit','token'});
h = B.(roles(num2str(code)));
end

function uCancelArc()
global PNTvar PNTmodel
if ~isempty(PNTvar(PNTmodel).from_arc), PNTvar(PNTmodel).from_arc = []; end
uClearTag('PNTui_arcfrom'); uClearTag('PNTui_band');
end

function uTool(code)
if uModelOpen(), uCancelArc(); end
PNToptions(code);
uIcons(false);
end

function uSelectTool()
if ~uModelOpen(), return; end
code = uActiveCode();
if code ~= 0
    h = uToolHandle(code); h.Value = 0;      % mouse-ul citeste direct Value: 0 = instrument oprit
end
uCancelArc(); uIcons(false);
end

function uClearTag(tag)
S = st();
if isempty(S.fig) || ~isgraphics(S.fig), return; end
h = findall(S.fig, 'Tag', tag);
if ~isempty(h), delete(h); end
end

function p = uCursor()
global PNTvar PNTmodel
cp = PNTvar(PNTmodel).axes.CurrentPoint; p = cp(1, 1:2);
end

function uSetCursor(x, y)
global PNTvar PNTmodel
S = st(); fig = S.fig;
ax = PNTvar(PNTmodel).axes; fp = getpixelposition(fig); ap = getpixelposition(ax);
xl = ax.XLim; yl = ax.YLim;
px = ap(1) + (x - xl(1))/diff(xl)*ap(3); py = ap(2) + (y - yl(1))/diff(yl)*ap(4);
set(fig, 'CurrentAxes', ax);
set(fig, 'CurrentPoint', [px/fp(3), py/fp(4)]);
end

function uDown()
global PNTvar PNTmodel
S = st(); fig = S.fig;
if ~uModelOpen() || S.h.mode.Value == 1
    PNToptions(32); return;
end
S.down = true; st(S);
type = fig.SelectionType; pre = uCounts(); preFrom = PNTvar(PNTmodel).from_arc; preCode = uActiveCode();
PNToptions(32);
try
    p = uCursor(); post = uCounts();
    if preCode == 0 && strcmp(type, 'normal')
        S = st(); S.sel = uHit(p(1), p(2)); st(S);
    elseif post(1) > pre(1)
        S = st(); S.sel = struct('kind', 'p', 'idx', post(1), 'id', ''); st(S);
    elseif post(2) > pre(2)
        S = st(); S.sel = struct('kind', 't', 'idx', post(2), 'id', ''); st(S);
    end
    if ~isempty(preFrom) && isempty(PNTvar(PNTmodel).from_arc) && post(3) == pre(3) && preCode == 29
        h = uHit(p(1), p(2));
        if strcmp(type, 'alt')
            uFlash('Arc anulat.', 2);
        elseif isempty(h)
            uFlash('Arc anulat (click în gol).', 2);
        else
            uFlash('Arc invalid: un arc leagă o poziție de o tranziție, nu două noduri de același tip.', 5);
        end
    end
    uOverlay();
catch err
    uNote(err);
end
end

function uMove()
S = st();
PNToptions(50);
try
    if uModelOpen() && S.h.mode.Value == 0
        uBand();
        if S.down, uOverlay(); end
    end
catch err
    uNote(err);
end
end

function uUp()
PNToptions(51);
S = st(); S.down = false; st(S);
try, if uModelOpen(), uOverlay(); end, catch err, uNote(err); end %#ok<CTCH>
end

function sel = uHit(x, y)
global PNTvar PNTmodel
V = PNTvar(PNTmodel); sel = [];
cx = floor(x); cy = floor(y);
for k = 1:min(V.nplaces, numel(V.places))
    q = struct(V.places(k));
    if q.value(1) == cx && q.value(2) == cy, sel = struct('kind', 'p', 'idx', k, 'id', q.id); return; end
end
for k = 1:min(V.ntrans, numel(V.trans))
    q = struct(V.trans(k));
    if q.value(1) == cx && q.value(2) == cy, sel = struct('kind', 't', 'idx', k, 'id', q.id); return; end
end
best = inf; bi = 0;
for k = 1:min(V.narcs, numel(V.arcs))
    q = struct(V.arcs(k));
    if ~isgraphics(q.handle_draw), continue; end
    xs = q.handle_draw.XData; ys = q.handle_draw.YData;
    for j = 1:numel(xs)-1
        d = uSegDist(x, y, xs(j), ys(j), xs(j+1), ys(j+1));
        if d < best, best = d; bi = k; end
    end
end
if bi > 0 && best < 0.22
    q = struct(V.arcs(bi)); sel = struct('kind', 'a', 'idx', bi, 'id', q.id);
end
end

function d = uSegDist(px, py, ax, ay, bx, by)
dx = bx - ax; dy = by - ay; L2 = dx^2 + dy^2;
if L2 == 0, d = hypot(px-ax, py-ay); return; end
t = min(max(((px-ax)*dx + (py-ay)*dy)/L2, 0), 1);
d = hypot(px - (ax+t*dx), py - (ay+t*dy));
end

function [x, y] = uSelPoint(sel)
global PNTvar PNTmodel
V = PNTvar(PNTmodel);
switch sel.kind
    case 'p', q = struct(V.places(sel.idx)); x = q.value(1) + 0.5; y = q.value(2) + 0.5;
    case 't', q = struct(V.trans(sel.idx));  x = q.value(1) + 0.5; y = q.value(2) + 0.5;
    case 'a'
        q = struct(V.arcs(sel.idx)); xs = q.handle_draw.XData; ys = q.handle_draw.YData;
        k = max(1, round(numel(xs)/2));
        if numel(xs) >= 2, x = (xs(k) + xs(min(k+1, end)))/2; y = (ys(k) + ys(min(k+1, end)))/2; else, x = xs(1); y = ys(1); end
end
end

function sel = uValidSel(sel)
global PNTvar PNTmodel
if isempty(sel), return; end
V = PNTvar(PNTmodel);
switch sel.kind
    case 'p', if sel.idx > min(V.nplaces, numel(V.places)), sel = []; return; end, q = struct(V.places(sel.idx));
    case 't', if sel.idx > min(V.ntrans, numel(V.trans)),   sel = []; return; end, q = struct(V.trans(sel.idx));
    case 'a', if sel.idx > min(V.narcs, numel(V.arcs)),     sel = []; return; end, q = struct(V.arcs(sel.idx));
end
if isempty(sel.id), sel.id = q.id; elseif ~strcmp(sel.id, q.id), sel = []; end
end

function uKey(e)
S = st();
if isempty(S.fig) || ~isgraphics(S.fig), return; end
mods = e.Modifier; ctrl = any(ismember(mods, {'control', 'command'})); shift = ismember('shift', mods);
k = e.Key; ch = e.Character;
if ctrl && strcmp(k, 'z')
    if shift, uRedo(); else, uUndo(); end
    return;
end
if ctrl && strcmp(k, 'y'), uRedo(); return; end
if ~uModelOpen() || S.h.mode.Value == 1 || ctrl, return; end
switch k
    case 'escape', uEscape();
    case {'delete', 'backspace'}, uDelete();
    case 'r', uRotate();
    case 'v', uSelectTool();
    case 'p', uToggleTool(27);
    case 't', uToggleTool(28);
    case 'a', uToggleTool(29);
    case 'e', uToggleTool(30);
    case 'j', uToggleTool(31);
    otherwise
        if any(strcmp(ch, {'+', '='})) || strcmp(k, 'add'), uTokens(+1);
        elseif any(strcmp(ch, {'-', '_'})) || strcmp(k, 'subtract'), uTokens(-1);
        end
end
end

function uToggleTool(code)
if uActiveCode() == code, uSelectTool(); return; end
h = uToolHandle(code); h.Value = 1; uTool(code);
end

function uEscape()
global PNTvar PNTmodel
if ~isempty(PNTvar(PNTmodel).from_arc)
    uCancelArc(); uFlash('Arc anulat.', 2);
elseif uActiveCode() ~= 0
    uSelectTool();
else
    S = st(); S.sel = []; st(S); uOverlay();
end
end

function uTokens(delta)
global PNTvar PNTmodel
S = st();
if isempty(S.sel) || S.sel.kind ~= 'p', uFlash('Selectează întâi o poziție (click pe ea), apoi apasă + sau -.', 4); return; end
p = PNTvar(PNTmodel).places(S.sel.idx); q = struct(p);
n = max(0, q.mark + delta);
if isfinite(q.capac) && n > q.capac, uFlash('Capacitatea poziției este depășită.', 3); return; end
p2 = set(p, 'Mark', n); PNTvar(PNTmodel).places(S.sel.idx) = p2;
im = PNTvar(PNTmodel).initial_marking;          % de aici citeste toolbox-ul la salvare / reset
if numel(im) < PNTvar(PNTmodel).nplaces, im(numel(im)+1:PNTvar(PNTmodel).nplaces) = 0; end
im(S.sel.idx) = n; PNTvar(PNTmodel).initial_marking = im;
q2 = struct(p2);
if isgraphics(q2.handle_text)
    if n > 0, q2.handle_text.String = num2str(n); else, q2.handle_text.String = ''; end
end
PNTvar(PNTmodel).need_save = 1;
end

function uRotate()
global PNTvar PNTmodel
S = st();
if ~uModelOpen(), return; end
if isempty(S.sel) || S.sel.kind ~= 't'
    uFlash('Selectează întâi o tranziție (click pe ea), apoi apasă Rotește (R).', 4); return;
end
tid = struct(PNTvar(PNTmodel).trans(S.sel.idx)).id;
f = uSnapshot();                       % starea curenta exacta
txt = fileread(f);
pat = ['(<Transition>\s*<Id>' regexptranslate('escape', tid) '</Id>.*?<Representation>)([A-Za-z]+)(</Representation>)'];
tok = regexp(txt, pat, 'tokens', 'once');
if isempty(tok), uFlash('Nu pot roti această tranziție.', 3); return; end
switch tok{2}
    case 'HorizontalLine',      nw = 'VerticalLine';
    case 'VerticalLine',        nw = 'HorizontalLine';
    case 'HorizontalRectangle', nw = 'VerticalRectangle';
    case 'VerticalRectangle',   nw = 'HorizontalRectangle';
    otherwise, uFlash('Această formă nu are orientare.', 3); return;
end
txt = regexprep(txt, pat, ['$1' nw '$3'], 'once');
S = st(); S.count = S.count + 1; nf = fullfile(S.dir, sprintf('s%04d.xml', S.count));
fid = fopen(nf, 'w'); fwrite(fid, txt); fclose(fid);
S.hist = [S.hist(1:S.pos), {nf}]; S.pos = S.pos + 1; S.sel = struct('kind', 't', 'idx', S.sel.idx, 'id', tid); st(S);
uRestore(nf);
uFlash(['Tranziția ' tid ' a fost rotită.'], 2);
end

function uDelete()
S = st();
if ~uModelOpen(), return; end
S.sel = uValidSel(S.sel); st(S);
if isempty(S.sel), uFlash('Nimic selectat: click pe un obiect (în modul Selectare), apoi Șterge.', 4); return; end
fig = S.fig; c0 = uCounts(); code = uActiveCode();
if code ~= 0, h = uToolHandle(code); h.Value = 0; end
uCancelArc();
[x, y] = uSelPoint(S.sel);
before = findall(fig, 'Type', 'uicontextmenu');
fig.SelectionType = 'alt'; uSetCursor(x, y);
PNToptions(32); PNToptions(51);
cm = setdiff(findall(fig, 'Type', 'uicontextmenu'), before);
d = findall(cm, 'Type', 'uimenu', 'Text', 'Delete');
if ~isempty(d), evalin('base', d(1).MenuSelectedFcn); end
if ~isempty(cm), delete(cm(isgraphics(cm))); end
fig.SelectionType = 'normal';
S = st(); S.sel = []; st(S);
if code ~= 0, h = uToolHandle(code); h.Value = 1; PNToptions(code); end
c1 = uCounts();
if any(c1 < c0), uFlash('Șters. (Ctrl/Cmd+Z = anulează)', 3); else, uFlash('Nu am putut șterge obiectul.', 3); end
uOverlay();
end

% =====================================================================
%  Suprapuneri grafice: selectie, arc in curs, tranzitii validate, ponderi
% =====================================================================
function uModelTick(~)
S = st(); explore = S.h.mode.Value == 1;
if ~S.orientSet, uDefaultOrient(); end
if ~explore, uHistoryTick(); end
uOverlay();
uHint();
end

function r = uRect(tag, pos, curv, color, lw, ls)
global PNTvar PNTmodel
ax = PNTvar(PNTmodel).axes;
r = findall(ax, 'Tag', tag);
if isempty(r) || ~isgraphics(r(1))
    r = rectangle(ax, 'Position', pos, 'Curvature', curv, 'EdgeColor', color, 'LineWidth', lw, 'LineStyle', ls, ...
        'FaceColor', 'none', 'Tag', tag, 'HitTest', 'off', 'PickableParts', 'none');
else
    r = r(1); r.Position = pos;
end
end

function uOverlay()
global PNTvar PNTmodel
C = uColors(); S = st();
if ~uModelOpen(), return; end
V = PNTvar(PNTmodel); ax = V.axes; explore = S.h.mode.Value == 1;
S.sel = uValidSel(S.sel); st(S);
if ~isempty(S.sel) && ~explore
    switch S.sel.kind
        case {'p', 't'}
            [x, y] = uSelPoint(S.sel);
            curv = [1 1]; if S.sel.kind == 't', curv = [0.2 0.2]; end
            uRect('PNTui_sel', [x-0.46 y-0.46 0.92 0.92], curv, C.sel, 1.8, '--');
            uClearTag('PNTui_selarc');
        case 'a'
            uClearTag('PNTui_sel');
            q = struct(V.arcs(S.sel.idx)); h = findall(ax, 'Tag', 'PNTui_selarc');
            if isempty(h)
                line(ax, q.handle_draw.XData, q.handle_draw.YData, 'Color', C.sel, 'LineWidth', 3.5, 'Tag', 'PNTui_selarc', 'HitTest', 'off', 'PickableParts', 'none');
            else
                set(h(1), 'XData', q.handle_draw.XData, 'YData', q.handle_draw.YData);
            end
    end
else
    uClearTag('PNTui_sel'); uClearTag('PNTui_selarc');
end
fa = V.from_arc;
if ~isempty(fa) && ~explore
    uRect('PNTui_arcfrom', [fa(1)+0.02 fa(2)+0.02 0.96 0.96], [1 1], C.acc, 3, '-');
    uBand();
else
    uClearTag('PNTui_arcfrom'); uClearTag('PNTui_band');
end
key = [uSig() '|' num2str(explore) '|' V.view_weight];
if explore
    marks = ''; for k = 1:min(V.nplaces, numel(V.places)), marks = [marks ',' num2str(struct(V.places(k)).mark)]; end %#ok<AGROW>
    ek = ['E' marks];
    if ~strcmp(S.enKey, ek)
        S.enKey = ek; st(S); uEnabledBoxes(V, C);
    end
else
    if ~isempty(S.enKey), delete(findall(ax, '-regexp', 'Tag', '^PNTui_en')); S.enKey = ''; st(S); end
end
S = st();
if ~strcmp(S.wKey, key)
    S.wKey = key; st(S); uWeights(V, C);
end
end

function uBand()
global PNTvar PNTmodel
C = uColors(); V = PNTvar(PNTmodel); fa = V.from_arc;
if isempty(fa), return; end
ax = V.axes; p = uCursor();
h = findall(ax, 'Tag', 'PNTui_band');
xs = [fa(1)+0.5 p(1)]; ys = [fa(2)+0.5 p(2)];
if isempty(h)
    line(ax, xs, ys, 'Color', C.acc, 'LineStyle', '--', 'LineWidth', 1.5, 'Tag', 'PNTui_band', 'HitTest', 'off', 'PickableParts', 'none');
else
    set(h(1), 'XData', xs, 'YData', ys);
end
end

function uEnabledBoxes(V, C)
ax = V.axes; delete(findall(ax, '-regexp', 'Tag', '^PNTui_en'));
nT = min(V.ntrans, numel(V.trans));
for t = 1:nT
    if uIsEnabled(V, t)
        q = struct(V.trans(t)); v = q.value;
        rectangle(ax, 'Position', [v(1)+0.04 v(2)+0.04 0.92 0.92], 'Curvature', [0.2 0.2], 'EdgeColor', C.ok, 'LineWidth', 2, ...
            'FaceColor', 'none', 'Tag', sprintf('PNTui_en%d', t), 'HitTest', 'off', 'PickableParts', 'none');
    end
end
end

function tf = uIsEnabled(V, t)
tf = true;
for k = 1:min(V.narcs, numel(V.arcs))
    q = struct(V.arcs(k));
    if q.transition ~= t, continue; end
    w = get(V.arcs(k), 'Weight'); pl = struct(V.places(q.place));
    if q.style == 3
        if pl.mark >= w, tf = false; return; end
    elseif strcmp(q.name, 'pre-arc') || q.style == 2
        if pl.mark < w, tf = false; return; end
    end
end
end

function uWeights(V, C)
ax = V.axes; delete(findall(ax, 'Tag', 'PNTui_w'));
if strcmp(V.view_weight, 'on'), return; end
for k = 1:min(V.narcs, numel(V.arcs))
    w = get(V.arcs(k), 'Weight');
    if isnumeric(w) && w > 1
        q = struct(V.arcs(k)); if ~isgraphics(q.handle_draw), continue; end
        xs = q.handle_draw.XData; ys = q.handle_draw.YData; i = max(1, floor(numel(xs)/2));
        mx = (xs(i) + xs(min(i+1, end)))/2; my = (ys(i) + ys(min(i+1, end)))/2;
        text(ax, mx, my, sprintf(' %d ', w), 'Tag', 'PNTui_w', 'FontSize', 9, 'FontWeight', 'bold', 'Color', C.acc, ...
            'BackgroundColor', C.card, 'EdgeColor', C.line, 'Margin', 1, 'HorizontalAlignment', 'center', 'HitTest', 'off', 'PickableParts', 'none');
    end
end
end

function uHint()
global PNTvar PNTmodel
S = st(); C = uColors();
if isempty(S.msg) || ~isgraphics(S.msg), return; end
V = PNTvar(PNTmodel); explore = S.h.mode.Value == 1; txt = '';
if explore
    cur = S.msg.String; if iscell(cur), cur = strjoin(cur, ' '); end
    if isempty(strtrim(char(cur))) || strncmp(char(cur), 'M = ', 4) || strcmp(char(cur), S.lastHint)
        m = zeros(1, min(V.nplaces, numel(V.places)));
        for k = 1:numel(m), m(k) = struct(V.places(k)).mark; end
        txt = ['M = [' strtrim(sprintf('%g ', m)) ']'];
        if numel(txt) > 40, txt = [txt(1:37) '...]']; end
    else
        return;
    end
    S.msg.ForegroundColor = C.txt;
elseif now < S.flashT
    txt = S.flash; S.msg.ForegroundColor = C.err;
    if contains(S.flash, {'anulat', 'Șters', 'rotit', 'Refăcut', 'Anulat'}), S.msg.ForegroundColor = C.acc; end
else
    S.msg.ForegroundColor = C.acc;
    fa = V.from_arc;
    if ~isempty(fa)
        if uKindAtCell(fa) == 'p', txt = 'Arc: alege tranziția destinație (Esc sau click dreapta = anulează)';
        else,                      txt = 'Arc: alege poziția destinație (Esc sau click dreapta = anulează)'; end
    else
        switch uActiveCode()
            case 27, txt = 'Poziție: click într-o celulă liberă (Esc = ieși)';
            case 28, txt = 'Tranziție: click într-o celulă liberă, apoi R = rotește';
            case 29, txt = 'Arc: click pe nodul de start (poziție sau tranziție)';
            case 30, txt = 'Editare: click pe un obiect pentru proprietăți';
            case 31, txt = 'Jeton: click pe o poziție pentru a adăuga un jeton';
            otherwise
                sel = uValidSel(S.sel);
                if isempty(sel), txt = 'Click = selectează · trage = mută · click dreapta = meniu';
                else
                    switch sel.kind
                        case 't', txt = ['Selectat ' sel.id ': R = rotește · Del = șterge'];
                        case 'p', txt = ['Selectat ' sel.id ': +/- jetoane · Del = șterge'];
                        otherwise, txt = ['Selectat ' sel.id ': Del = șterge'];
                    end
                end
        end
    end
end
cur = S.msg.String; if iscell(cur), cur = strjoin(cur, ' '); end
if ~strcmp(char(cur), txt), S.msg.String = txt; end
S.lastHint = txt; st(S);
end

function kind = uKindAtCell(c)
global PNTvar PNTmodel
V = PNTvar(PNTmodel); kind = 'p';
for k = 1:min(V.ntrans, numel(V.trans))
    if isequal(struct(V.trans(k)).value, c(1:2)), kind = 't'; return; end
end
end
