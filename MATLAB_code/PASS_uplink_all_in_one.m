function results = PASS_uplink_all_in_one(varargin)

cfg = parseConfiguration(fileparts(mfilename('fullpath')),varargin{:});

experiments = {
    'fig3',         @figure03_convergence
    'fig4',         @figure04_minimum_rate
    'fig5',         @figure05_sum_rate
    'fig6',         @figure06_outage
    'fig7',         @figure07_front_end
    'fig8',         @figure08_pa_count_and_correlation
    'fig9',         @figure09_wdma_placement_and_sic
    'fig10',        @figure10_location_aware
    'fig11',        @figure11_scalability
    'fig12',        @figure12_placement_sensitivity
    'table6',       @table6_residual_sic
    'table7',       @table7_access_refinement
    'table8',       @table8_placement_range
    'propositions', @propositions_check};
unknown = setdiff(cfg.Run,experiments(:,1));
assert(isempty(unknown),'PASS:UnknownExperiment','Unknown experiment: %s',strjoin(unknown,', '));

S = commonFrontEnd(cfg);
results = struct('config',cfg,'parameters',S.p);
for e = 1:size(experiments,1)
    name = experiments{e,1};
    if ~any(strcmp(cfg.Run,name)), continue; end
    logFile = fullfile(cfg.OutputDirectory,'logs',[name '.txt']);
    if isfile(logFile), delete(logFile); end
    diary(logFile); stopLog = onCleanup(@() diary('off'));
    fprintf('\n=== %s ===\n',name);
    started = tic;
    out = experiments{e,2}(S,cfg);
    fprintf('[%s finished in %.0f s]\n',name,toc(started));
    clear stopLog
    results.(name) = out;
    save(fullfile(cfg.OutputDirectory,'data',[name '.mat']),'-struct','out');
end
fprintf('\nAll requested experiments completed.\n');
end

%% ===== Simulation settings and system parameters (Table 5) =====

function cfg = parseConfiguration(folder,varargin)
% simulation settings, the defaults are those of the paper
everything = [compose('fig%d',3:12) compose('table%d',6:8) {'propositions'}];
ip = inputParser;
ip.FunctionName = 'PASS_uplink';
count = @(x) isnumeric(x) && isscalar(x) && x>=2 && x==floor(x);
flag = @(x) isscalar(x) && (islogical(x) || isnumeric(x));
addParameter(ip,'Run',everything,@(x) ischar(x) || isstring(x) || iscellstr(x));
addParameter(ip,'Quick',false,flag);              % few layouts, to test the code
addParameter(ip,'Nmc',10000,count);               % layouts per rate point
addParameter(ip,'NmcOutage',100000,count);        % layouts for Fig. 6
addParameter(ip,'NmcSIC',2000,count);             % layouts for Table 6
addParameter(ip,'NmcScale',10000,count);          % layouts per point of Fig. 11
addParameter(ip,'NetworkSizes',[2 4 8 12 16 24 32],@(x) isnumeric(x) && all(x>=2)); % numbers of users K in Fig. 11
addParameter(ip,'NmcPlacement',1000,count);       % layouts for Tables 7-8 and the propositions
addParameter(ip,'SearchCycles',120,count);        % cycles of the whole-waveguide search of Table 8
addParameter(ip,'Seed',7,count);                  % seed of the main layouts
addParameter(ip,'MakePlots',true,flag);
addParameter(ip,'OutputDirectory',fullfile(folder,'results'),@(x) ischar(x) || isstring(x));
parse(ip,varargin{:});
cfg = ip.Results;
cfg.Run = cellstr(cfg.Run);
cfg.OutputDirectory = char(cfg.OutputDirectory);
cfg.PowerGrid = -35:5:0;                          % per-user transmit power [dBm]
cfg.Pref = -20;                                   % reference power [dBm]
if cfg.Quick
    cfg.Nmc = 500; cfg.NmcOutage = 5000; cfg.NmcSIC = 200; cfg.NmcScale = 100; cfg.NmcPlacement = 100; cfg.SearchCycles = 20;
    if any(strcmp(ip.UsingDefaults,'OutputDirectory')), cfg.OutputDirectory = fullfile(folder,'results_quick'); end
end
for part = {'figures','data','logs'}
    if ~isfolder(fullfile(cfg.OutputDirectory,part{1})), mkdir(fullfile(cfg.OutputDirectory,part{1})); end
end
end

function p = systemParameters(varargin)
% system parameters of Table 5, name-value pairs replace the defaults
p = struct( ...
    'c',2.99792458e8, ...      % speed of light [m/s]
    'fc',28e9, ...             % carrier frequency [Hz]
    'neff',1.4, ...            % effective refractive index of the waveguide
    'L',10, ...                % waveguide length and length of the service area [m]
    'D',10, ...                % width of the service area [m]
    'H',3, ...                 % waveguide height [m]
    'K',4, ...                 % users
    'M',4, ...                 % waveguides and feeds
    'N',8, ...                 % active PAs per waveguide
    'xf',0, ...                % feed position [m]
    'kappa',0.08, ...          % in-waveguide loss [dB/m]
    'noise_dBm',-90, ...       % per-feed noise power [dBm]
    'stepFraction',1/8, ...    % grid step lambda/8 of eq. (48)
    'offsets',4, ...           % candidate offsets nu = -4,...,4 of eq. (48)
    'Tmax',500, ...            % largest number of PA updates of Algorithm 1
    'relTol',1e-12);           % smallest relative increase of F that Algorithm 1 accepts
for i = 1:2:numel(varargin)
    assert(isfield(p,varargin{i}),'PASS:UnknownParameter','Unknown parameter %s.',varargin{i});
    p.(varargin{i}) = varargin{i+1};
end
p.lam   = p.c/p.fc;                     % free-space wavelength [m]
p.lamg  = p.lam/p.neff;                 % guided wavelength [m]
p.alpha = p.kappa*log(10)/20;           % amplitude attenuation [Np/m], eq. (9)
p.chi   = 1/sqrt(p.N);                  % coupling per PA, N|chi|^2 = 1
p.Dmin  = p.lam/2;                      % minimum PA spacing [m]
p.step  = p.stepFraction*p.lam;         % grid step of eq. (48) [m]
p.ym    = linspace(1,9,p.M);            % waveguide y-positions 1 + 8(m-1)/(M-1) [m]
assert(p.K<=p.M,'PASS:InvalidDimensions','One feed per user requires K <= M.');
assert((p.N-1)*p.Dmin<=p.L,'PASS:InfeasibleSpacing','The PAs do not fit on the waveguide.');
end

function S = commonFrontEnd(cfg)
% main layouts and their common placement by Algorithm 1
S = struct('p',systemParameters());
if ~any(ismember(cfg.Run,{'fig3','fig4','fig5','fig7','fig8','fig9','fig10','fig12','table6'})), return; end
started = tic;
[S.Ux,S.Uy] = drawUsers(cfg.Seed,cfg.Nmc,S.p);
[S.X,S.g,S.trace] = coordinateSearch(S.Ux,S.Uy,S.p);
fprintf('Common placement for %d layouts: %.0f s\n',cfg.Nmc,toc(started));
if any(ismember(cfg.Run,{'fig4','fig5','fig7','fig10'}))
    S.sweep = powerSweep(S,cfg);
    fprintf('Power sweep: %.0f s\n',toc(started));
end
end

function W = powerSweep(S,cfg)
% rates of all schemes over the power grid for Figs. 4, 5, 7 and 10
p = S.p;
uniform = feedChannel(S.Ux,S.Uy,uniformPositions(cfg.Nmc,p),p);
fixed = fixedArrayChannel(S.Ux,S.Uy,p);
near = distanceOrder(S.Ux,S.Uy,p);
for j = 1:numel(cfg.PowerGrid)
    rho = snrLinear(cfg.PowerGrid(j),p);
    f = stageRates(S.g,rho);
    tdma = tdmaRates(S.g,rho);
    W.TDMA(:,j) = min(tdma,[],2);
    W.TDMAsum(:,j) = sum(tdma,2);
    [W.WDMA(:,j),W.WDMAsum(:,j)] = wdmaExhaustive(S.g,rho);
    W.WDMAMMSE(:,j) = wdmaAllFeed(f);
    W.WDMAstrong(:,j) = wdmaStrongestFeed(S.g,rho);
    W.NOMA(:,j) = nomaExact(f);
    W.NOMAnear(:,j) = min(nomaOrderRates(f,near),[],2);
    W.RSMA2(:,j) = rsmaTwoStream(S.g,rho);
    [W.RSMA(:,j),W.MACsum(:,j)] = rsmaExact(f);
    W.RSMAuniform(:,j) = rsmaExact(stageRates(uniform,rho));
    W.RSMAfixed(:,j) = rsmaExact(stageRates(fixed,rho));
end
tol = 1e-9; % orderings of eq. (36) and Proposition 2
assert(all(W.NOMA<=W.RSMA+tol & W.RSMA2<=W.RSMA+tol & W.WDMAMMSE<=W.NOMA+tol & ...
    p.K*W.RSMA<=W.MACsum+tol,'all'),'PASS:Invariant','A rate exceeds its theoretical bound.');
end

%% ===== Fig. 3 =====

function out = figure03_convergence(S,cfg)
% Fig. 3: mean of F(X^(t))/F(X^(0)), eq. (43), against the update index t of Algorithm 1
p = S.p;
final = S.trace(end);
within = find(S.trace>=final*(1-1e-3),1)-1;
out = struct('update',0:p.Tmax,'meanNormalizedObjective',S.trace,'updateWithinPointOnePercent',within);
fprintf('Final value %.3f; within 0.1%% of it at update %d\n',final,within);
if ~cfg.MakePlots, return; end
f = figure('Color','w','Name','Placement convergence');
plot(0:p.Tmax,S.trace,'LineWidth',1.6); hold on;
xline(within,':',sprintf('0.1%% at update %d',within),'LabelVerticalAlignment','middle');
grid on; xlim([0 p.Tmax]);
xlabel('Coordinate-update index');
ylabel('Mean F(X^{(t)})/F(X^{(0)})');
saveFigure(f,'figure3',cfg);
end

%% ===== Fig. 4 =====

function out = figure04_minimum_rate(S,cfg)
% Fig. 4: average minimum-user rate R_min, eq. (87), against the per-user transmit power
% TDMA eq. (57), single-feed WDMA eqs. (18) and (44), all-feed MMSE WDMA eq. (25),
% NOMA eqs. (26) and (45), two-sub-stream RSMA eq. (40), generalized RSMA eq. (33)
W = S.sweep; x = cfg.PowerGrid;
names = {'TDMA','WDMA','WDMAMMSE','NOMA','RSMA2','RSMA'};
styles = {'TDMA','WDMA','WDMA-MMSE','NOMA','RSMA2','RSMA'};
out = struct('power_dBm',x,'layouts',cfg.Nmc);
values = zeros(numel(x),6);
for i = 1:6
    values(:,i) = mean(W.(names{i}),1).';
    out.(names{i}) = values(:,i).';
    out.([names{i} '_CI95']) = confidence95(W.(names{i}));
end
printTable('P (dBm)',x,names,values);
v = values(x==cfg.Pref,:);
fprintf('At %g dBm: RSMA is %.1f%% above NOMA; two sub-streams reach %.1f%% of the ideal rate\n', ...
    cfg.Pref,100*(v(6)/v(4)-1),100*v(5)/v(6));
if ~cfg.MakePlots, return; end
f = figure('Color','w','Name','Minimum-user rate versus power'); hold on; box on;
for i = 1:6, plotScheme(styles{i},x,values(:,i)); end
setPowerAxis(x);
ylabel('Average minimum-user rate (bit/s/Hz)');
legend('Location','northwest');
saveFigure(f,'figure4',cfg);
end

%% ===== Fig. 5 =====

function out = figure05_sum_rate(S,cfg)
% Fig. 5: average sum spectral efficiency R_sum, eq. (88), against the per-user transmit power
% NOMA and generalized RSMA reach the sum capacity of eq. (29)
W = S.sweep; x = cfg.PowerGrid;
out = struct('power_dBm',x,'layouts',cfg.Nmc,'NOMA_RSMA',mean(W.MACsum,1),'TDMA',mean(W.TDMAsum,1), ...
    'WDMA',mean(W.WDMAsum,1));
printTable('P (dBm)',x,{'NOMA = RSMA','TDMA','WDMA'},[out.NOMA_RSMA; out.TDMA; out.WDMA].');
if ~cfg.MakePlots, return; end
f = figure('Color','w','Name','Sum spectral efficiency versus power');
h = plot(x,out.NOMA_RSMA,'-d',x,out.TDMA,'-o',x,out.WDMA,'-s','LineWidth',1.5);
fillMarkers(h,{'RSMA','TDMA','WDMA'});
setPowerAxis(x);
ylabel('Average sum spectral efficiency (bit/s/Hz)');
legend('NOMA = ideal RSMA sum capacity','TDMA','WDMA','Location','northwest');
saveFigure(f,'figure5',cfg);
end

%% ===== Fig. 6 =====

function out = figure06_outage(S,cfg)
% Fig. 6: system outage probability, eq. (89), against the power (a) and the target rate R_th (b)
p = S.p; n = cfg.NmcOutage;
power = -35:0; target = 1; targets = 0.1:0.1:3;
names = {'TDMA','WDMA','NOMA','Generalized RSMA'};
[Ux,Uy] = drawUsers(cfg.Seed+1000,n,p);
hitsPower = zeros(4,numel(power)); hitsTarget = zeros(4,numel(targets));
for s = 1:10000:n
    i = s:min(n,s+9999);
    [~,g] = coordinateSearch(Ux(i,:),Uy(i,:),p);
    for j = 1:numel(power)
        R = fairRates(g,snrLinear(power(j),p));
        R = R(:,[1 2 4 5]);
        hitsPower(:,j) = hitsPower(:,j)+sum(R<target,1).';
        if power(j)==cfg.Pref
            for q = 1:4, hitsTarget(q,:) = hitsTarget(q,:)+sum(R(:,q)<targets,1); end
        end
    end
end
out = struct('schemes',{names},'layouts',n,'power_dBm',power,'target',target,'versusPower',hitsPower/n, ...
    'targets',targets,'versusTarget',hitsTarget/n);
[out.versusPowerLow95,out.versusPowerHigh95] = wilsonInterval(hitsPower,n);
[out.versusTargetLow95,out.versusTargetHigh95] = wilsonInterval(hitsTarget,n);
v = out.versusPower(:,power==cfg.Pref);
fprintf('Outage at %g dBm, target %g bit/s/Hz: TDMA %.5f, WDMA %.5f, NOMA %.5f, RSMA %.5f (NOMA/RSMA = %.0f)\n', ...
    cfg.Pref,target,v,v(3)/v(4));
if ~cfg.MakePlots, return; end
f = figure('Color','w','Name','System outage');
tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
floorValue = 0.5/n;
keys = {'TDMA','WDMA','NOMA','RSMA'};
panels = {power,out.versusPower,1:4:numel(power); targets,out.versusTarget,1:3:numel(targets)};
for a = 1:2
    nexttile; hold on; box on;
    h = gobjects(4,1);
    for q = [1 3 4 2]
        style = schemeStyle(keys{q});
        h(q) = plot(panels{a,1},max(panels{a,2}(q,:),floorValue),style{1},'Color',style{2}, ...
            'MarkerFaceColor',style{2},'MarkerSize',7,'LineWidth',1.4,'MarkerIndices',panels{a,3});
    end
    set(gca,'YScale','log'); grid on; ylim([floorValue 1]);
    if a==1
        xlim([-35 0]); xticks(-35:5:0); xlabel({'Transmit power per user (dBm)','(a) Outage versus power'});
        ylabel('System outage probability');
        text(-34,2e-5,sprintf('R_{th} = %g bit/s/Hz',target),'VerticalAlignment','bottom');
    else
        xlim([0.1 3]); xlabel({'Target rate R_{th} (bit/s/Hz)','(b) Outage versus target rate'}); ylabel('System outage probability');
    end
end
leg = legend(h,names,'NumColumns',4); leg.Layout.Tile = 'north';
squarePanels(f);
saveFigure(f,'figure6',cfg);
end

%% ===== Fig. 7 =====

function out = figure07_front_end(S,cfg)
% Fig. 7: generalized-RSMA fair rate t*, eq. (33), of the optimized PASS, the uniform PASS
% of eq. (47) and the fixed array of eqs. (91)-(92)
W = S.sweep; x = cfg.PowerGrid;
out = struct('power_dBm',x,'layouts',cfg.Nmc,'fixedArray',mean(W.RSMAfixed,1), ...
    'uniformPASS',mean(W.RSMAuniform,1),'optimizedPASS',mean(W.RSMA,1));
printTable('P (dBm)',x,{'fixed array','uniform','optimized'},[out.fixedArray; out.uniformPASS; out.optimizedPASS].');
j = x==cfg.Pref;
fprintf('At %g dBm the optimized PASS gains %.1f%% over uniform PASS and %.1f%% over the fixed array\n',cfg.Pref, ...
    100*(out.optimizedPASS(j)/out.uniformPASS(j)-1),100*(out.optimizedPASS(j)/out.fixedArray(j)-1));
if ~cfg.MakePlots, return; end
f = figure('Color','w','Name','Front-end comparison');
h = plot(x,out.fixedArray,'-o',x,out.uniformPASS,'-s',x,out.optimizedPASS,'-d','LineWidth',1.5); fillMarkers(h);
setPowerAxis(x);
ylabel('Average ideal-RSMA minimum-user rate (bit/s/Hz)');
legend('Fixed array','Uniform PASS','Optimized PASS','Location','northwest');
saveFigure(f,'figure7',cfg);
end

%% ===== Fig. 8 =====

function out = figure08_pa_count_and_correlation(S,cfg)
% Fig. 8: R_min, eq. (87), against the number of PAs N (a) and the squared
% feed-domain correlation zeta of eq. (90) (b)
p = S.p; rho = snrLinear(cfg.Pref,p); B = cfg.Nmc;
names = {'TDMA','WDMA','WDMA-MMSE','NOMA','RSMA'};
% Fig. 8(a): uniform start of eq. (47) and start at the centers of N equal segments
N = [2 4 6 8];
uniform = zeros(4,5); centered = zeros(4,5);
for i = 1:4
    pN = systemParameters('N',N(i));
    [~,g] = coordinateSearch(S.Ux,S.Uy,pN);
    uniform(i,:) = mean(fairRates(g,rho),1);
    X0 = repmat(reshape(((1:N(i))-0.5)*p.L/N(i),1,1,N(i)),B,p.M,1);
    [~,g] = coordinateSearch(S.Ux,S.Uy,pN,X0);
    centered(i,:) = mean(fairRates(g,rho),1);
end
fprintf('Uniform start\n'); printTable('N',N,names,uniform);
fprintf('Start at the centers of N equal segments\n'); printTable('N',N,names,centered);
% Fig. 8(b): channels of eqs. (93)-(95)
norms = sqrt(sum(abs(S.g).^2,3));
Q = channelBasis(S.g);
zeta = 0:0.05:1;
level = zeros(numel(zeta),5); half = zeros(numel(zeta),5);
for i = 1:numel(zeta)
    g = correlatedChannel(Q,norms,zeta(i));
    realized = abs(sum(conj(g(:,1,:)).*g(:,2,:),3)).^2./(norms(:,1).*norms(:,2)).^2;
    assert(max(abs(realized-zeta(i)))<1e-10,'PASS:Correlation','The prescribed correlation is not met.');
    R = fairRates(g,rho);
    level(i,:) = mean(R,1); half(i,:) = confidence95(R);
end
fprintf('Controlled correlation\n'); printTable('zeta',zeta,names,level);
fine = 0.60:0.02:0.84; noma = zeros(size(fine));
for i = 1:numel(fine), noma(i) = mean(nomaFairRate(correlatedChannel(Q,norms,fine(i)),rho)); end
i = find(noma<level(1,1),1);
crossing = fine(i-1)+(noma(i-1)-level(1,1))/(noma(i-1)-noma(i))*(fine(i)-fine(i-1));
aligned = repmat(reshape(eye(p.M,p.K),1,p.M,p.K),B,1);
wdmaAligned = [mean(wdmaExhaustive(correlatedChannel(aligned,norms,0),rho)) ...
    mean(wdmaExhaustive(correlatedChannel(aligned,norms,1),rho))];
fprintf('NOMA falls below TDMA at zeta = %.3f; WDMA with a feed-aligned basis: %.3f (zeta = 0), %.3f (zeta = 1)\n', ...
    crossing,wdmaAligned);
out = struct('schemes',{names},'layouts',B,'N',N,'uniformStart',uniform,'centeredStart',centered,'zeta',zeta, ...
    'versusZeta',level,'versusZeta_CI95',half,'crossingNOMA_TDMA',crossing,'WDMA_feedAligned',wdmaAligned);
if ~cfg.MakePlots, return; end
f = figure('Color','w','Name','PA count and channel correlation');
tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
label = 'Avg. min-user rate (bit/s/Hz)';
nexttile;
h = plot(N,uniform(:,2),'-s',N,uniform(:,4),'-^',N,uniform(:,5),'-d','LineWidth',1.5);
fillMarkers(h,names([2 4 5]));
grid on; xticks(N); ylim([0 2.2]); xlabel({'Active PAs per waveguide N','(a) Active-PA count'}); ylabel(label);
legend('WDMA','NOMA','Generalized RSMA','Location','northwest');
nexttile; hold on; box on;
symbols = {'-s','-^','-d'}; column = [2 4 5];
for s = 1:3
    c = column(s); i = 1:2:numel(zeta);
    h = plot(zeta,level(:,c),symbols{s},'LineWidth',1.25,'MarkerIndices',i); fillMarkers(h,names(c));
    errorbar(zeta(i),level(i,c),half(i,c),'LineStyle','none','LineWidth',1.25,'Color',h.Color,'HandleVisibility','off');
end
grid on; xlim([0 1]); ylim([0 2.2]); xlabel({'Squared feed-domain correlation \zeta','(b) Feed correlation \zeta'}); ylabel(label);
legend('WDMA','NOMA','Generalized RSMA','Location','northeast');
squarePanels(f);
saveFigure(f,'figure8',cfg);
end

%% ===== Fig. 9 =====

function out = figure09_wdma_placement_and_sic(S,cfg)
% Fig. 9: WDMA rate of eq. (44) on its own placement (a) and residual SIC (b)
% with NOMA by eq. (96) and the generalized-RSMA bound of eqs. (97)-(98)
p = S.p; rho = snrLinear(cfg.Pref,p);
common = mean(fairRates(S.g,rho),1);
[~,g] = coordinateSearch(S.Ux,S.Uy,p,[],@(x) wdmaExhaustive(x,rho));
specific = mean(wdmaExhaustive(g,rho));
fprintf('WDMA %.4f on the common and %.4f on its own placement (+%.0f%%); NOMA %.4f, RSMA %.4f\n', ...
    common(2),specific,100*(specific/common(2)-1),common(4:5));
beta = [0 0.03 0.06 0.10 0.15 0.20];
noma = zeros(size(beta)); rsma = zeros(size(beta));
for i = 1:numel(beta)
    noma(i) = mean(nomaExact(stageRatesResidual(S.g,rho,beta(i))));
    rsma(i) = mean(rsmaResidual(S.g,rho,beta(i)));
end
printTable('beta',beta,{'NOMA','RSMA bound'},[noma; rsma].');
out = struct('layouts',cfg.Nmc,'WDMA_common',common(2),'WDMA_specific',specific,'NOMA_common',common(4), ...
    'RSMA_common',common(5),'TDMA',common(1),'beta',beta,'NOMA',noma,'RSMA_bound',rsma);
if ~cfg.MakePlots, return; end
f = figure('Color','w','Name','WDMA placement and residual SIC');
tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
nexttile;
b = bar([common(2) specific common(4) common(5)]); grid on;
labelBars(b,'%.3f'); ylim([0 1.12*common(5)]);
set(gca,'XTick',1:4,'XTickLabel',{'WDMA common','WDMA specific','NOMA common','RSMA common'});
xtickangle(18); xlabel('(a) WDMA-specific placement');
ylabel('Avg. min-user rate (bit/s/Hz)');
nexttile;
h = plot(beta,rsma,'-d',beta,noma,'-^','LineWidth',1.5); fillMarkers(h,{'RSMA','NOMA'}); hold on;
yline(common(1),'-.','LineWidth',1.6,'Color',[0.3 0.3 0.3]);
yline(common(2),':','LineWidth',1.6,'Color',[0.3 0.3 0.3]);
grid on; ylim([0 2.4]); xlabel({'Residual-SIC factor \beta','(b) Residual-SIC sensitivity'});
ylabel('Avg. min-user rate (bit/s/Hz)');
legend('Generalized RSMA bound','NOMA','TDMA (no SIC)','WDMA (no SIC)','Location','northeast');
squarePanels(f);
saveFigure(f,'figure9',cfg);
end

%% ===== Fig. 10 =====

function out = figure10_location_aware(S,cfg)
% Fig. 10: distance-ordered NOMA, eq. (26), and strongest-feed WDMA against the optimal
% NOMA order of eq. (45) and the optimal WDMA assignment of eq. (44)
p = S.p; W = S.sweep; x = cfg.PowerGrid;
out = struct('power_dBm',x,'layouts',cfg.Nmc,'NOMA',mean(W.NOMA,1),'NOMA_distance',mean(W.NOMAnear,1), ...
    'WDMA',mean(W.WDMA,1),'WDMA_strongestFeed',mean(W.WDMAstrong,1));
printTable('P (dBm)',x,{'NOMA','distance','WDMA','strongest'}, ...
    [out.NOMA; out.NOMA_distance; out.WDMA; out.WDMA_strongestFeed].');
j = x==cfg.Pref;
fprintf('At %g dBm: distance order %.1f%% of optimal NOMA, strongest feed %.1f%% of optimal WDMA\n',cfg.Pref, ...
    100*out.NOMA_distance(j)/out.NOMA(j),100*out.WDMA_strongestFeed(j)/out.WDMA(j));
rho = snrLinear(cfg.Pref,p);
% Section VIII-L: nearest-first, farthest-first and random SIC orders
near = distanceOrder(S.Ux,S.Uy,p);
channels = {'common',S.g; 'uniform',feedChannel(S.Ux,S.Uy,uniformPositions(cfg.Nmc,p),p); ...
    'fixed',fixedArrayChannel(S.Ux,S.Uy,p)};
rng(5,'twister');
for c = 1:3
    f = stageRates(channels{c,2},rho);
    best = mean(nomaExact(f));
    share = 100/best*[mean(min(nomaOrderRates(f,near),[],2)) mean(min(nomaOrderRates(f,fliplr(near)),[],2)) ...
        mean(nomaRandomOrder(f,10))];
    ratio = energyRatio(channels{c,2});
    out.order.(channels{c,1}) = struct('nearestFarthestRandom_pct',share,'medianEnergyRatio',ratio);
    fprintf('%-8s nearest %.1f%%, farthest %.1f%%, random %.1f%% of the optimum; energy ratio %.2f\n', ...
        channels{c,1},share,ratio);
end
if ~cfg.MakePlots, return; end
f = figure('Color','w','Name','Location-aware access');
h = plot(x,out.NOMA,'-^',x,out.NOMA_distance,'--v',x,out.WDMA,'-s',x,out.WDMA_strongestFeed,'--o', ...
    'LineWidth',1.5);
fillMarkers(h,{'NOMA','NOMA','WDMA','WDMA'});
setPowerAxis(x);
ylabel('Average minimum-user rate (bit/s/Hz)');
legend('NOMA exhaustive order','NOMA distance order','WDMA exhaustive assignment', ...
    'WDMA strongest-feed assignment','Location','northwest');
saveFigure(f,'figure10',cfg);
end

%% ===== Fig. 11 =====

function out = figure11_scalability(~,cfg)
% Fig. 11: R_min, eq. (87), for K = M (a) and M = 32 (b), and the gap of the low-complexity
% rules to the exact optimum (c)
names = {'TDMA','WDMA','WDMA-MMSE','NOMA','RSMA'};
K = cfg.NetworkSizes; nK = numel(K); B = cfg.NmcScale; largest = max(K);
joint = zeros(nK,5); fixedM = zeros(nK,5); half = zeros(nK,5); gap = zeros(nK,4);
energy = zeros(nK,1); sir = zeros(nK,1);
rng(5,'twister');
orderStream = rng;
for i = 1:nK % Fig. 11(a): K = M
    p = systemParameters('K',K(i),'M',K(i),'Tmax',max(500,125*K(i))); % Tmax: the same number of sweeps for every K
    [Ux,Uy] = drawUsers(11+K(i),B,p);
    rng(orderStream);
    [R,rules,e,r] = networkRates(Ux,Uy,p,snrLinear(cfg.Pref,p));
    orderStream = rng;
    joint(i,:) = mean(R,1);
    half(i,:) = confidence95(R);
    gap(i,2:4) = 100*(1-mean(rules,1)./joint(i,[4 4 2]));
    energy(i) = mean(e); sir(i) = median(r);
end
[Ux,Uy] = drawUsers(11+largest,B,systemParameters('K',largest,'M',largest));
for i = 1:nK % Fig. 11(b): M = 32
    if K(i)==largest, fixedM(i,:) = joint(i,:); continue; end
    p = systemParameters('K',K(i),'M',largest,'Tmax',max(500,125*largest));
    fixedM(i,:) = mean(networkRates(Ux(:,1:K(i)),Uy(:,1:K(i)),p,snrLinear(cfg.Pref,p)),1);
end
fprintf('K = M, %d layouts per point\n',B); printTable('K',K,names,joint);
fprintf('95%% confidence half-width\n'); printTable('K',K,names,half);
fprintf('M = %d\n',largest); printTable('K',K,names,fixedM);
fprintf('Gap to the exact optimum (%%), K = M\n');
printTable('K',K,{'greedy SIC','distance','random','strongest'},gap);
fprintf('K = M: energy of the weakest user relative to K = %d, and median best-feed SIR of the weakest user\n',K(1));
printTable('K',K,{'energy','SIR (dB)'},[energy/energy(1) sir]);
fprintf('RSMA over NOMA (%%)\n');
printTable('K',K,{'K = M',sprintf('M = %d',largest)},100*[joint(:,5)./joint(:,4)-1 fixedM(:,5)./fixedM(:,4)-1]);
ranking = @(T) all(T(:,5)>T(:,4) & T(:,4)>T(:,3) & T(:,3)>T(:,1) & T(:,1)>T(:,2));
fprintf('RSMA > NOMA > all-feed WDMA > TDMA > WDMA at every size: %d (K = M), %d (M = %d)\n', ...
    ranking(joint),ranking(fixedM),largest);
out = struct('schemes',{names},'layouts',B,'K',K,'equalFeeds',joint,'equalFeeds_CI95',half,'fixedFeeds',fixedM, ...
    'feeds',largest,'gapGreedyDistanceRandomStrongest_pct',gap,'weakestUserEnergy',energy,'medianBestFeedSIR_dB',sir);
if ~cfg.MakePlots, return; end
f = figure('Color','w','Name','Scalability','Units','centimeters','Position',[2 2 27 10]);
tiledlayout(1,3,'TileSpacing','compact','Padding','compact');
data = {joint,fixedM};
labels = {{'Users and feeds K = M','(a) Users and feeds grow together'}, ...
    {sprintf('Users K (M = %d feeds)',largest),'(b) Only the users grow'}};
for a = 1:2
    ax = nexttile; hold on; box on; grid on;
    for c = [5 4 3 1 2], plotScheme(names{c},K,data{a}(:,c)); end
    xlim([K(1) largest]); xticks(K); ylim([0 1.08*max(data{a}(:,5))]);
    xlabel(labels{a}); ylabel('Avg. min-user rate (bit/s/Hz)');
    set(ax,'FontSize',10);
end
leg = legend('NumColumns',5); leg.Layout.Tile = 'north'; leg.FontSize = 10;
ax = nexttile; hold on; box on; grid on;
orange = schemeStyle('NOMA'); blue = schemeStyle('WDMA');
x = 1:nK;
yline(0,'-','Color','k','HandleVisibility','off');
b1 = bar(x,gap(:,2),0.27,'FaceColor',orange{2},'DisplayName','Distance-ordered NOMA');
b2 = bar(x+0.28,gap(:,4),0.27,'FaceColor',blue{2},'DisplayName','Strongest-feed WDMA');
m1 = plot(x-0.28,gap(:,1),'d','Color','k','MarkerFaceColor',orange{2},'MarkerSize',7, ...
    'DisplayName','Greedy SIC (0 at every K)');
m2 = errorbar(x,gap(:,3),zeros(1,nK),zeros(1,nK),0.2*ones(1,nK),0.2*ones(1,nK),'LineStyle','none','Color','k', ...
    'LineWidth',2.2,'CapSize',0,'DisplayName','Random-order NOMA');
labelBars(b1,'%.1f',90,gap(:,3)); labelBars(b2,'%.1f',90);
xlim([0.4 nK+0.6]); xticks(x); xticklabels(string(K)); ylim([-0.06 1.65]*max(gap,[],'all'));
xlabel({'Users and feeds K = M','(c) Gap of the low-complexity rules'}); ylabel('Gap to the exact optimum (%)');
set(ax,'FontSize',10);
legend([m1 m2 b1 b2],'Location','northwest','FontSize',9);
drawnow;
saveFigure(f,'figure11',cfg);
end

function [R,rules,energy,sir] = networkRates(Ux,Uy,p,rho)
% common placement and R_min of eq. (87) for one network size of Fig. 11
B = size(Ux,1);
R = zeros(B,5); rules = zeros(B,3); energy = zeros(B,1); sir = zeros(B,1);
block = max(50,floor(4e6/(p.K*p.M*p.N)));
for s = 1:block:B
    i = s:min(B,s+block-1);
    [~,g] = coordinateSearch(Ux(i,:),Uy(i,:),p);
    R(i,:) = fairRates(g,rho);
    if nargout<2, continue; end
    E = errorMatrix(g,rho);
    rules(i,1) = min(nomaSuccessive(E,distanceOrder(Ux(i,:),Uy(i,:),p)),[],2);
    for draw = 1:10
        [~,order] = sort(rand(numel(i),p.K),2);
        rules(i,2) = rules(i,2)+min(nomaSuccessive(E,order),[],2)/10;
    end
    rules(i,3) = wdmaStrongestFeed(g,rho);
    energy(i) = weakestUserEnergy(g);
    gain = abs(g).^2;
    sir(i) = 10*log10(min(max(gain./(sum(gain,2)-gain),[],3),[],2));
end
end

%% ===== Fig. 12 =====

function out = figure12_placement_sensitivity(S,cfg)
% Fig. 12: R_min, eq. (87), against the grid step of eq. (48) (a) and the number of
% starting geometries when each scheme keeps its best start in each layout (b)
p = S.p; rho = snrLinear(cfg.Pref,p); B = cfg.Nmc;
names = {'TDMA','WDMA','WDMA-MMSE','NOMA','RSMA'};
fraction = [2 4 8 16 32]; nGrid = numel(fraction); % grid step lambda/fraction of eq. (48)
grids = zeros(nGrid,5);
for i = 1:nGrid
    q = systemParameters('stepFraction',1/fraction(i),'offsets',fraction(i)/2);
    [~,g] = coordinateSearch(S.Ux,S.Uy,q);
    grids(i,:) = mean(fairRates(g,rho),1);
end
fprintf('Grid step lambda/q, window +-lambda/2\n'); printTable('q',fraction,names,grids);
starts = zeros(7,5); best = zeros(7,5); rsma = zeros(B,7); inOrder = false(B,7); kept = -inf(B,5);
for i = 1:7
    if i==1, g = S.g; else, [~,g] = coordinateSearch(S.Ux,S.Uy,p,randomPositions(100+i-1,B,p)); end
    R = fairRates(g,rho);
    starts(i,:) = mean(R,1);
    kept = max(kept,R); best(i,:) = mean(kept,1);
    rsma(:,i) = R(:,5);
    inOrder(:,i) = R(:,5)>=R(:,4) & R(:,4)>R(:,1) & R(:,1)>R(:,2);
end
fprintf('Start 0 is uniform, 1-6 are random\n'); printTable('start',0:6,names,starts);
fprintf('Best of the first n starts in each layout\n'); printTable('n',1:7,names,best);
spread = 100*(max(rsma,[],2)-min(rsma,[],2))./mean(rsma,2);
t = starts(:,5);
out = struct('schemes',{names},'layouts',B,'gridFraction',fraction,'versusGrid',grids,'versusStart',starts, ...
    'bestOfStarts',best,'spreadOfMeans_pct',100*(max(t)-min(t))/mean(t),'meanSpreadPerLayout_pct',mean(spread), ...
    'rankingShare_pct',100*mean(inOrder,'all'));
fprintf(['RSMA mean varies by %.1f%% over the starts; single layouts spread by %.1f%% on average; ' ...
    'best start per layout %.3f (uniform %.3f); ranking kept in %.1f%% of the layout-start pairs\n'], ...
    out.spreadOfMeans_pct,out.meanSpreadPerLayout_pct,best(7,5),t(1),out.rankingShare_pct);
if ~cfg.MakePlots, return; end
f = figure('Color','w','Name','Placement sensitivity','Units','centimeters','Position',[2 2 22 9.5]);
tiledlayout(1,2,'TileSpacing','compact','Padding','compact');
shown = [1 2 3 5 7]; % numbers of starts shown in Fig. 12(b)
data = {grids,best(shown,:)};
ticks = {compose('\\lambda/%d',fraction),compose('%d',shown)};
labels = {{'Placement grid step','(a) Grid step'},{'Number of starting geometries','(b) Best start in each layout'}};
column = [5 4 1 2];
for a = 1:2
    ax = nexttile; hold on; box on; grid on;
    h = bar(data{a}(:,column),0.9);
    for c = 1:4
        style = schemeStyle(names{column(c)});
        set(h(c),'FaceColor',style{2},'DisplayName',style{3});
    end
    labelBars(h,'%.3f',90);
    set(ax,'XTick',1:size(data{a},1),'XTickLabel',ticks{a},'XGrid','off','FontSize',10);
    xtickangle(0);
    ylim([0 1.2*max([grids(:,5); best(:,5)])]);
    xlabel(labels{a}); ylabel('Avg. min-user rate (bit/s/Hz)');
end
leg = legend('NumColumns',4); leg.Layout.Tile = 'north'; leg.FontSize = 10;
drawnow;
saveFigure(f,'figure12',cfg);
end

%% ===== Table 6 =====

function out = table6_residual_sic(S,cfg)
% Table 6: two-sub-stream RSMA, eq. (40), against NOMA with residual SIC, eqs. (96)-(98)
p = S.p; g = S.g(1:min(cfg.NmcSIC,cfg.Nmc),:,:);
beta = 0:0.05:0.2; power = [-20 -10]; share = 0:0.1:1;
out = struct('layouts',size(g,1),'beta',beta,'power_dBm',power);
for a = 1:2
    rho = snrLinear(power(a),p);
    for i = 1:numel(beta)
        R = zeros(size(g,1),numel(share));
        for s = 1:numel(share), R(:,s) = rsmaTwoStream(g,rho,beta(i),share(s)); end
        noma = nomaExact(stageRatesResidual(g,rho,beta(i)));
        assert(max(abs(R(:,1)-noma))<1e-9,'PASS:Split','share = 0 must be NOMA.');
        out.NOMA(a,i) = mean(noma);
        out.equalSplit(a,i) = mean(R(:,6));
        out.bestSplit(a,i) = mean(max(R,[],2));
        out.bound(a,i) = mean(rsmaResidual(g,rho,beta(i)));
    end
    fprintf('P = %g dBm, average minimum-user rates\n',power(a));
    printTable('beta',beta,{'NOMA','equal split','best split','bound'}, ...
        [out.NOMA(a,:); out.equalSplit(a,:); out.bestSplit(a,:); out.bound(a,:)].');
end
out.equalGain_pct = 100*(out.equalSplit./out.NOMA-1);
out.bestGain_pct = 100*(out.bestSplit./out.NOMA-1);
for a = 1:2
    fprintf('P = %g dBm, gain over NOMA: equal split',power(a)); fprintf(' %+.1f%%',out.equalGain_pct(a,:));
    fprintf('; best split'); fprintf(' %+.1f%%',out.bestGain_pct(a,:)); fprintf('\n');
end
end

%% ===== Table 7 =====

function out = table7_access_refinement(S,cfg)
% Table 7: access-specific refinement of the common placement, eq. (86)
p = S.p; power = -50:10:-10;
[Ux,Uy] = drawUsers(31,cfg.NmcPlacement,p);
[X,g] = coordinateSearch(Ux,Uy,p);
out = struct('layouts',cfg.NmcPlacement,'power_dBm',power,'schemes',{{'RSMA','NOMA'}});
solvers = {@rsmaFairRate,@nomaFairRate};
for i = 1:numel(power)
    rho = snrLinear(power(i),p);
    for c = 1:2
        before = solvers{c}(g,rho);
        [~,refined] = coordinateSearch(Ux,Uy,p,X,@(x) solvers{c}(x,rho));
        after = solvers{c}(refined,rho);
        assert(all(after>=before-1e-12),'PASS:Refinement','The refinement lowered a rate.');
        out.common(i,c) = mean(before);
        out.specific(i,c) = mean(after);
    end
end
out.gain_pct = 100*(out.specific./out.common-1);
printTable('P (dBm)',power,{'RSMA common','specific','gain %','NOMA common','specific','gain %'}, ...
    [out.common(:,1) out.specific(:,1) out.gain_pct(:,1) out.common(:,2) out.specific(:,2) out.gain_pct(:,2)]);
end

%% ===== Table 8 =====

function out = table8_placement_range(S,cfg)
% Table 8: common placement against the whole-waveguide search without and with refinement
p = S.p; power = -50:10:0; jumps = 60; B = cfg.NmcPlacement;
names = {'TDMA','WDMA','WDMA-MMSE','NOMA','RSMA'};
[Ux,Uy] = drawUsers(31,B,p);
[X1,g1] = coordinateSearch(Ux,Uy,p);
[X2,g2] = waveguideSearch(Ux,Uy,p,X1,cfg.SearchCycles,jumps,32);
[~,g3] = waveguideSearch(Ux,Uy,p,X2,ceil(cfg.SearchCycles/2),jumps,33);
F = [mean(weakestUserEnergy(g1)) mean(weakestUserEnergy(g2)) mean(weakestUserEnergy(g3))];
local = 1e3*abs(X1-uniformPositions(B,p));
moved = 1e3*abs(X2-sort(X1,3));
out = struct('schemes',{names},'layouts',B,'power_dBm',power,'meanF',F,'medianMoveCommon_mm',median(local,'all'), ...
    'p95MoveCommon_mm',prctile(local,95,'all'),'medianMoveWhole_mm',median(moved,'all'));
fprintf('Mean F grows by a factor %.2f over the whole waveguide; 50%% more updates add %.1f%%\n',F(2)/F(1),100*(F(3)/F(2)-1));
fprintf('Median PA displacement: %.1f mm (95%%: %.1f mm) for Algorithm 1, %.0f mm for the whole waveguide\n', ...
    out.medianMoveCommon_mm,out.p95MoveCommon_mm,out.medianMoveWhole_mm);
for i = 1:numel(power)
    rho = snrLinear(power(i),p);
    out.common(i,:) = mean(fairRates(g1,rho),1);
    out.whole(i,:) = mean(fairRates(g2,rho),1);
end
fprintf('Common placement\n'); printTable('P (dBm)',power,names,out.common);
fprintf('Whole-waveguide placement\n'); printTable('P (dBm)',power,names,out.whole);
solvers = {@rsmaFairRate,@nomaFairRate}; column = [5 4];
for i = 1:5
    rho = snrLinear(power(i),p);
    for c = 1:2
        [~,g] = coordinateSearch(Ux,Uy,p,X2,@(x) solvers{c}(x,rho));
        out.refined(i,c) = mean(solvers{c}(g,rho));
    end
end
out.refinementGain_pct = 100*(out.refined./out.whole(1:5,column)-1);
out.commonShare_pct = 100*out.common(1:5,column)./out.refined;
fprintf('Scheme-specific refinement of the whole-waveguide placement\n');
printTable('P (dBm)',power(1:5),{'RSMA refined','gain %','common/ref %','NOMA refined','gain %','common/ref %'}, ...
    [out.refined(:,1) out.refinementGain_pct(:,1) out.commonShare_pct(:,1) ...
    out.refined(:,2) out.refinementGain_pct(:,2) out.commonShare_pct(:,2)]);
end

%% ===== Propositions 2-5 and Remark 1 =====

function out = propositions_check(S,cfg)
% checks of Propositions 2-5 and Remark 1: eqs. (60), (67), (79), (81) and (85)
p = S.p; power = -60:10:0;
[Ux,Uy] = drawUsers(31,cfg.NmcPlacement,p);
[~,g] = coordinateSearch(Ux,Uy,p);
F = weakestUserEnergy(g);
names = {'TDMA','WDMA','WDMA-MMSE','NOMA','RSMA','RSMA2'};
ceilingRatio = zeros(numel(power),6); linearRatio = zeros(numel(power),6);
for i = 1:numel(power)
    rho = snrLinear(power(i),p);
    R = [fairRates(g,rho) rsmaTwoStream(g,rho)];
    ceiling = log2(1+rho*F);
    assert(all(R<=R(:,5)+1e-9,'all'),'PASS:Proposition2','A scheme exceeds generalized RSMA.');
    assert(all(R(:,5)<=ceiling+1e-9),'PASS:Proposition2','Generalized RSMA exceeds the ceiling.');
    assert(max(abs(wdmaBottleneck(g,rho)-R(:,2)))<1e-12,'PASS:Proposition4','The matching is not exact.');
    f = stageRates(g,rho);
    assert(max(abs(min(nomaOrderRates(f,nomaGreedyOrder(f)),[],2)-R(:,4)))<1e-12, ...
        'PASS:Proposition5','The greedy SIC order is not optimal.');
    ceilingRatio(i,:) = mean(R./ceiling,1);
    linearRatio(i,:) = mean(R./(rho*F/log(2)),1);
end
fprintf('Fair rate divided by the ceiling log2(1+gamma F) (Proposition 2)\n'); printTable('P (dBm)',power,names,ceilingRatio);
fprintf('Fair rate divided by gamma F/ln 2 (Proposition 3: tends to 1, except single-feed WDMA)\n');
printTable('P (dBm)',power,names,linearRatio);
fprintf('All checks of Propositions 2-5 passed on %d layouts\n',cfg.NmcPlacement);
for K = [2 4 6 8] % Propositions 4-5 and Remark 1 against exhaustive search
    q = systemParameters('K',K,'M',K);
    [Ux,Uy] = drawUsers(50+K,cfg.Nmc,q);
    [~,g] = coordinateSearch(Ux,Uy,q);
    for P = [-40 -20 0]
        rho = snrLinear(P,q);
        f = stageRates(g,rho);
        assert(max(abs(min(nomaSuccessive(errorMatrix(g,rho)),[],2)-nomaExact(f)))<1e-9, ...
            'PASS:Proposition5','The greedy SIC order is not optimal at K = %d.',K);
        assert(max(abs(rsmaPolymatroid(g,rho)-rsmaExact(f)))<1e-7, ...
            'PASS:Polymatroid','The polymatroid solver differs from the subset search at K = %d.',K);
        if K<=6
            assert(max(abs(wdmaBottleneck(g,rho)-wdmaExhaustive(g,rho)))<1e-12, ...
                'PASS:Proposition4','The matching is not exact at K = %d.',K);
        end
    end
    fprintf('K = M = %d: the solvers without enumeration agree with the exhaustive ones (%d layouts, 3 powers)\n',K,cfg.Nmc);
end
out = struct('schemes',{names},'layouts',cfg.NmcPlacement,'power_dBm',power,'ratioToCeiling',ceilingRatio, ...
    'ratioToFirstOrder',linearRatio);
end

%% ===== Channel model, eqs. (3)-(11) and (91)-(95) =====

function [Ux,Uy] = drawUsers(seed,B,p)
% K users uniform over the L x D service area
rng(seed,'twister');
Ux = p.L*rand(B,p.K);
Uy = p.D*rand(B,p.K);
end

function X = uniformPositions(B,p)
% uniform start of eq. (47)
X = repmat(reshape(linspace(0,p.L,p.N),1,1,p.N),B,p.M,1);
end

function X = randomPositions(seed,B,p)
% random start that satisfies eqs. (3)-(4)
rng(seed,'twister');
X = sort(rand(B,p.M,p.N)*(p.L-(p.N-1)*p.Dmin),3)+reshape((0:p.N-1)*p.Dmin,1,1,p.N);
end

function rho = snrLinear(P_dBm,p)
% gamma = P/sigma^2
rho = 10.^((P_dBm-p.noise_dBm)/10);
end

function h = cascadedResponse(dx,dy2,ell,p)
% h = a*b of eqs. (6)-(10)
r = sqrt(dx.^2+dy2+p.H^2);
h = (p.chi*p.lam/(4*pi))./r.*exp(-p.alpha*ell-2i*pi*(r/p.lam+ell/p.lamg));
end

function h = paResponses(Ux,Uy,X,p)
% h_{k,m,n} of eq. (10) for every user and PA
[B,M,N] = size(X);
X = reshape(X,B,1,M,N);
h = cascadedResponse(Ux-X,(Uy-reshape(p.ym,1,1,M)).^2,abs(X-p.xf),p);
end

function g = feedChannel(Ux,Uy,X,p)
% feed-domain channel g_{k,m} of eq. (11)
g = sum(paResponses(Ux,Uy,X,p),4);
end

function g = fixedArrayChannel(Ux,Uy,p)
% fixed array of eqs. (91)-(92)
d = sqrt((Ux-p.L/2).^2+(Uy-reshape(p.ym,1,1,p.M)).^2+p.H^2);
g = p.lam./(4*pi*d).*exp(-2i*pi*d/p.lam);
end

function Q = channelBasis(g)
% orthonormal basis Q of eq. (93)
[B,K,M] = size(g);
Q = complex(zeros(B,M,K));
for b = 1:B
    [q,~] = qr(reshape(g(b,:,:),K,M).','econ');
    Q(b,:,:) = q;
end
end

function g = correlatedChannel(Q,norms,zeta)
% channels with squared correlation zeta and unchanged norms, eqs. (93)-(95)
[B,M,K] = size(Q);
s = sqrt(zeta);
J = ones(K)/K;
root = sqrt(max(0,1-s))*(eye(K)-J)+sqrt(1+(K-1)*s)*J; % Gamma_zeta^(1/2) of eq. (94)
g = complex(zeros(B,K,M));
for k = 1:K
    g(:,k,:) = norms(:,k).*sum(Q.*reshape(root(:,k),1,1,K),3);
end
end

%% ===== PA placement, eqs. (43)-(53) =====

function F = weakestUserEnergy(g)
% F(X) of eq. (43)
F = min(sum(abs(g).^2,3),[],2);
end

function [X,g,trace] = coordinateSearch(Ux,Uy,p,X,objective)
% Algorithm 1: ascent on F(X) of eq. (43) over the candidates of eq. (48), monotone by eq. (53)
B = size(Ux,1); K = p.K; M = p.M; N = p.N;
if nargin<4 || isempty(X), X = uniformPositions(B,p); end
common = nargin<5 || isempty(objective);
h = paResponses(Ux,Uy,X,p);
g = sum(h,4);
energy = sum(abs(g).^2,3);
if common, F = min(energy,[],2); else, F = objective(g); end
F0 = F;
trace = ones(1,p.Tmax+1);
offsets = (-p.offsets:p.offsets)*p.step;
C = numel(offsets);
stall = zeros(B,1);
active = true(B,1);
for t = 1:p.Tmax
    n = mod(t-1,N)+1;
    m = mod(floor((t-1)/N),M)+1;
    r = find(active); R = numel(r);
    candidates = X(r,m,n)+offsets;
    lower = 0; upper = p.L;
    if n>1, lower = X(r,m,n-1)+p.Dmin; end
    if n<N, upper = X(r,m,n+1)-p.Dmin; end
    valid = candidates>=lower-1e-12 & candidates<=upper+1e-12;
    valid(:,p.offsets+1) = true;
    x = reshape(candidates,R,1,C);
    hNew = cascadedResponse(Ux(r,:)-x,(Uy(r,:)-p.ym(m)).^2,abs(x-p.xf),p);
    gNew = g(r,:,m)-h(r,:,m,n)+hNew;
    if common
        others = energy(r,:)-abs(g(r,:,m)).^2;
        value = reshape(min(others+abs(gNew).^2,[],2),R,C);
    else
        gTrial = repmat(reshape(g(r,:,:),R,1,K,M),1,C);
        gTrial(:,:,:,m) = permute(gNew,[1 3 2]);
        value = reshape(objective(reshape(gTrial,R*C,K,M)),R,C);
    end
    value(~valid) = -Inf;
    [best,j] = max(value,[],2);
    a = find(best>F(r)+p.relTol*abs(F(r)));
    stall(r) = stall(r)+1;
    if ~isempty(a)
        i = r(a); pick = j(a);
        X(i,m,n) = candidates(a+(pick-1)*R);
        column = a+(0:K-1)*R+(pick-1)*R*K;
        h(i,:,m,n) = reshape(hNew(column),[],K);
        chosen = reshape(gNew(column),[],K);
        energy(i,:) = energy(i,:)-abs(g(i,:,m)).^2+abs(chosen).^2;
        g(i,:,m) = chosen;
        F(i) = best(a);
        stall(i) = 0;
    end
    active = stall<M*N;
    trace(t+1) = mean(F./F0);
    if ~any(active), trace(t+2:end) = trace(t+1); break; end
end
g = feedChannel(Ux,Uy,X,p);
end

function [X,g] = waveguideSearch(Ux,Uy,p,X,cycles,jumps,seed)
% Table 8: ascent on F(X) of eq. (43) over the whole waveguide, finished by Algorithm 1
rng(seed,'twister');
B = size(Ux,1); M = p.M; N = p.N; K = p.K;
h = paResponses(Ux,Uy,X,p);
g = sum(h,4);
F = weakestUserEnergy(g);
offsets = (-p.offsets:p.offsets)*p.step;
C = numel(offsets)+jumps;
for t = 1:cycles*M*N
    n = mod(t-1,N)+1;
    m = mod(floor((t-1)/N),M)+1;
    candidates = [X(:,m,n)+offsets, p.L*rand(B,jumps)];
    x = reshape(candidates,B,1,C);
    neighbors = reshape(X(:,m,[1:n-1 n+1:N]),B,1,N-1);
    valid = candidates>=0 & candidates<=p.L & min(abs(candidates-neighbors),[],3)>=p.Dmin-1e-12;
    hNew = cascadedResponse(Ux-x,(Uy-p.ym(m)).^2,abs(x-p.xf),p);
    gNew = g(:,:,m)-h(:,:,m,n)+hNew;
    others = sum(abs(g).^2,3)-abs(g(:,:,m)).^2;
    value = reshape(min(others+abs(gNew).^2,[],2),B,C);
    value(~valid) = -Inf;
    [best,j] = max(value,[],2);
    a = find(best>F*(1+p.relTol));
    if isempty(a), continue; end
    X(a,m,n) = candidates(a+(j(a)-1)*B);
    column = a+(0:K-1)*B+(j(a)-1)*B*K;
    h(a,:,m,n) = reshape(hNew(column),[],K);
    g(a,:,m) = reshape(gNew(column),[],K);
    F(a) = best(a);
end
X = sort(X,3);
assert(min(diff(X,1,3),[],'all')>=p.Dmin-1e-9 && min(X,[],'all')>=0 && max(X,[],'all')<=p.L, ...
    'PASS:InfeasiblePlacement','The whole-waveguide search returned an infeasible placement.');
[X,g] = coordinateSearch(Ux,Uy,p,X);
end

%% ===== Rates of the access schemes, eqs. (17)-(45) and (57)-(98) =====

function W = gramMatrix(g)
[B,K,~] = size(g);
W = complex(zeros(B,K,K));
for i = 1:K
    for j = i:K
        W(:,i,j) = sum(conj(g(:,i,:)).*g(:,j,:),3);
        if j>i, W(:,j,i) = conj(W(:,i,j)); end
    end
end
end

function W = addInterferer(W,k,a)
W = W-(a./(1+a.*real(W(:,k,k)))).*W(:,:,k).*W(:,k,:);
end

function [logdet,W] = addInterferers(W,a)
logdet = zeros(size(W,1),1);
for k = find(a(:).'>0)
    logdet = logdet+log2(1+a(k)*real(W(:,k,k)));
    W = addInterferer(W,k,a(k));
end
end

function f = stageRates(g,rho)
% MMSE rate of each user for every set of undecoded users, eqs. (22) and (25)-(26)
[B,K,~] = size(g);
f = nan(B,K,2^K);
W = gramMatrix(g);
level = repmat({W},1,K+1);
for k = 1:K, f(:,k,1) = log2(1+rho*real(W(:,k,k))); end
for A = 1:2^K-1
    in = logical(bitget(A,1:K));
    t = find(in,1);
    W = addInterferer(level{t+1},t,rho);
    level(1:t) = {W};
    for k = find(~in), f(:,k,A+1) = log2(1+rho*max(real(W(:,k,k)),0)); end
end
end

function f = stageRatesResidual(g,rho,beta)
% stage rates with the residual covariance of eq. (96)
[B,K,~] = size(g);
f = nan(B,K,2^K);
W0 = gramMatrix(g);
for A = 0:2^K-1
    in = bitget(A,1:K);
    for k = find(~in)
        a = rho*(in+beta*(1-in)); a(k) = 0;
        [~,W] = addInterferers(W0,a);
        f(:,k,A+1) = log2(1+rho*max(real(W(:,k,k)),0));
    end
end
end

function R = tdmaRates(g,rho)
% TDMA rate of eq. (57)
K = size(g,2);
R = log2(1+K*rho*sum(abs(g).^2,3))/K;
end

function R = wdmaRateMatrix(g,rho)
% W_{k,m} of eq. (78), the WDMA rate of eqs. (17)-(18) on feed m
gain = abs(g).^2;
R = log2(1+rho*gain./(rho*(sum(gain,2)-gain)+1));
end

function [rate,sumRate] = wdmaExhaustive(g,rho)
% max-min WDMA rate over all feed assignments, eq. (44)
[B,K,M] = size(g);
R = wdmaRateMatrix(g,rho);
assignments = injectiveAssignments(M,K);
rate = -inf(B,1);
sumRate = zeros(B,1);
for i = 1:size(assignments,1)
    r = R(:,1,assignments(i,1));
    lowest = r; total = r;
    for k = 2:K
        r = R(:,k,assignments(i,k));
        lowest = min(lowest,r);
        if nargout>1, total = total+r; end
    end
    if nargout>1
        better = lowest>rate;
        sumRate(better) = total(better);
    end
    rate = max(rate,lowest);
end
end

function A = injectiveAssignments(M,K)
persistent cachedM cachedK cachedA
if ~isequal([cachedM cachedK],[M K])
    sets = nchoosek(1:M,K);
    cachedA = zeros(0,K);
    for c = 1:size(sets,1), cachedA = [cachedA; perms(sets(c,:))]; end
    cachedM = M; cachedK = K;
end
A = cachedA;
end

function rate = wdmaBottleneck(g,rho)
% Proposition 4: max-min WDMA assignment of eq. (79) by bisection and bipartite matching
[B,K,M] = size(g);
R = wdmaRateMatrix(g,rho);
rate = zeros(B,1);
for b = 1:B
    w = reshape(R(b,:,:),K,M);
    levels = sort(w(:));
    low = 1; high = K*M;
    while low<high
        middle = ceil((low+high)/2);
        if sprank(sparse(w>=levels(middle)))==K, low = middle; else, high = middle-1; end
    end
    rate(b) = levels(low);
end
end

function rate = wdmaStrongestFeed(g,rho)
% strongest-feed WDMA assignment of Section VIII-L
[B,K,M] = size(g);
gain = abs(g).^2;
R = wdmaRateMatrix(g,rho);
[~,order] = sort(max(gain,[],3),2,'descend');
taken = false(B,M);
rate = inf(B,1);
row = (1:B).';
for q = 1:K
    k = order(:,q);
    index = row+(k-1)*B+(0:M-1)*B*K;
    free = gain(index);
    free(taken) = -Inf;
    [~,m] = max(free,[],2);
    taken(row+(m-1)*B) = true;
    rate = min(rate,R(row+(k-1)*B+(m-1)*B*K));
end
end

function rate = wdmaAllFeed(f)
% all-feed MMSE WDMA: first-stage SINR of eq. (25)
K = size(f,2);
rate = inf(size(f,1),1);
for k = 1:K, rate = min(rate,f(:,k,2^K-2^(k-1))); end
end

function rate = nomaExact(f)
% max-min NOMA rate over all SIC orders, eq. (45)
[B,K,~] = size(f);
V = -inf(B,2^K);
V(:,1) = Inf;
for R = 1:2^K-1
    for k = find(bitget(R,1:K))
        rest = R-2^(k-1);
        V(:,R+1) = max(V(:,R+1),min(f(:,k,rest+1),V(:,rest+1)));
    end
end
rate = V(:,end);
end

function rates = nomaOrderRates(f,order)
% NOMA user rates of eq. (26) for a given SIC order
[B,K,~] = size(f);
rates = zeros(B,K);
left = (2^K-1)*ones(B,1);
row = (1:B).';
for q = 1:K
    k = order(:,q);
    left = left-2.^(k-1);
    rates(row+(k-1)*B) = f(row+(k-1)*B+left*B*K);
end
end

function order = nomaGreedyOrder(f)
% greedy SIC order of Proposition 5, eq. (81)
[B,K,~] = size(f);
order = zeros(B,K);
left = (2^K-1)*ones(B,1);
for q = 1:K
    stage = -inf(B,K);
    for k = 1:K
        i = find(bitget(left,k));
        stage(i,k) = f(i+(k-1)*B+(left(i)-2^(k-1))*B*K);
    end
    [~,order(:,q)] = max(stage,[],2);
    left = left-2.^(order(:,q)-1);
end
end

function order = distanceOrder(Ux,Uy,p)
% nearest-first SIC order of Section VIII-L
[~,order] = sort((Ux-p.L/2).^2+(Uy-mean(p.ym)).^2,2);
end

function rate = nomaRandomOrder(f,draws)
% NOMA fair rate of random SIC orders, eq. (26)
[B,K,~] = size(f);
rate = zeros(B,1);
for i = 1:draws
    [~,order] = sort(rand(B,K),2);
    rate = rate+min(nomaOrderRates(f,order),[],2)/draws;
end
end

function rates = nomaSuccessive(E,order)
% NOMA user rates of eq. (26) from E, with the greedy order of eq. (81) if no order is given
[B,K,~] = size(E);
rates = zeros(B,K);
left = true(B,K);
row = (1:B).';
for q = 1:K
    if nargin<2
        err = inf(B,K);
        for k = 1:K, err(left(:,k),k) = real(E(left(:,k),k,k)); end
        [~,k] = min(err,[],2);
    else
        k = order(:,q);
    end
    column = E(row+(0:K-1)*B+(k-1)*B*K);
    err = real(column(row+(k-1)*B));
    rates(row+(k-1)*B) = -log2(err);
    left(row+(k-1)*B) = false;
    if q<K, E = E-(column./err).*reshape(conj(column),B,1,K); end
end
end

function E = errorMatrix(g,rho)
% MMSE error covariance E, user k has the SINR 1/E(k,k)-1 of eq. (80)
K = size(g,2);
E = permute(pageinv(rho*permute(gramMatrix(g),[2 3 1])+eye(K)),[3 1 2]);
end

function [rate,sumCapacity] = rsmaExact(f)
% generalized-RSMA fair rate t* of eq. (33) from the subset capacities C(S) of eq. (31)
[B,K,~] = size(f);
C = zeros(B,2^K);
rate = inf(B,1);
for A = 1:2^K-1
    in = bitget(A,1:K);
    k = find(in,1);
    rest = A-2^(k-1);
    C(:,A+1) = C(:,rest+1)+f(:,k,rest+1);
    rate = min(rate,C(:,A+1)/sum(in));
end
sumCapacity = C(:,end);
end

function rate = rsmaResidual(g,rho,beta)
% generalized-RSMA bound with residual SIC, eqs. (97)-(98)
[B,K,~] = size(g);
W = gramMatrix(g);
rate = inf(B,1);
for A = 1:2^K-1
    in = bitget(A,1:K);
    C = addInterferers(W,rho*(in+beta*(1-in)))-addInterferers(W,rho*beta*(1-in));
    rate = min(rate,C/sum(in));
end
end

function rate = rsmaTwoStream(g,rho,beta,share)
% two-sub-stream RSMA of eqs. (37)-(40), residual SIC factor beta of eq. (96)
if nargin<3, beta = 0; end
if nargin<4, share = 0.5; end
[B,K,~] = size(g);
W0 = gramMatrix(g);
rate = -inf(B,1);
for permutation = perms(1:K).'
    user = [permutation; flipud(permutation)];
    power = [share*ones(K,1); (1-share)*ones(K,1)];
    R = zeros(B,K);
    W = W0;
    for s = 2*K:-1:1
        k = user(s);
        if power(s)==0, continue; end
        if beta>0
            weight = zeros(1,K);
            for q = s+1:2*K, weight(user(q)) = weight(user(q))+power(q); end
            for q = 1:s-1, weight(user(q)) = weight(user(q))+beta*power(q); end
            [~,W] = addInterferers(W0,rho*weight);
        end
        R(:,k) = R(:,k)+log2(1+rho*power(s)*max(real(W(:,k,k)),0));
        if beta==0, W = addInterferer(W,k,rho*power(s)); end
    end
    rate = max(rate,min(R,[],2));
end
end

function [rate,gap] = rsmaPolymatroid(g,rho)
% Remark 1: t* by Wolfe's minimum-norm point with the bounds of eq. (85)
[B,K,~] = size(g);
A = rho*permute(gramMatrix(g),[2 3 1])+eye(K);
sizes = (1:K).';
rate = zeros(B,1); gap = zeros(B,1);
for b = 1:B
    Ab = A(:,:,b);
    Ab = (Ab+Ab')/2;
    [~,order] = sort(real(diag(Ab)));
    V = zeros(K,1); V(order) = 2*log2(real(diag(chol(Ab(order,order)))));
    weight = 1; x = V; low = -Inf; high = Inf;
    for iteration = 1:100*K
        [sorted,order] = sort(x);
        corner = 2*log2(real(diag(chol(Ab(order,order)))));
        high = min(high,min(cumsum(corner)./sizes));
        low = max(low,sorted(1));
        if high-low<=1e-10*high, break; end
        point = zeros(K,1); point(order) = corner;
        if any(max(abs(V-point),[],1)<=1e-13*high), break; end
        V(:,end+1) = point; weight(end+1,1) = 0;
        while true
            a = -((V(:,2:end)-V(:,1))\V(:,1));
            a = [1-sum(a); a];
            if all(a>1e-13), weight = a; break; end
            j = a<=1e-13;
            step = min(weight(j)./max(weight(j)-a(j),realmin));
            weight = step*a+(1-step)*weight;
            keep = weight>1e-13;
            V = V(:,keep); weight = weight(keep)/sum(weight(keep));
        end
        x = V*weight;
    end
    rate(b) = low;
    gap(b) = high-low;
end
assert(max(gap)<1e-7,'PASS:Polymatroid','The bounds on the RSMA fair rate did not meet (gap %.1e).',max(gap));
end

function R = fairRates(g,rho)
% R_min of eq. (87) for TDMA, single-feed WDMA, all-feed WDMA, NOMA and generalized RSMA
[B,K,M] = size(g);
R = zeros(B,5);
R(:,1) = min(tdmaRates(g,rho),[],2);
if factorial(M)/factorial(M-K)<=24, R(:,2) = wdmaExhaustive(g,rho); else, R(:,2) = wdmaBottleneck(g,rho); end
if K>8 % Propositions 4-5 and Remark 1
    E = errorMatrix(g,rho);
    for k = 1:K, R(:,3) = max(R(:,3),real(E(:,k,k))); end
    R(:,3) = -log2(R(:,3));
    R(:,4) = min(nomaSuccessive(E),[],2);
    R(:,5) = rsmaPolymatroid(g,rho);
    return;
end
block = layoutBlock(K);
for s = 1:block:B
    i = s:min(B,s+block-1);
    f = stageRates(g(i,:,:),rho);
    R(i,3) = wdmaAllFeed(f);
    R(i,4) = nomaExact(f);
    R(i,5) = rsmaExact(f);
end
end

function n = layoutBlock(K)
n = floor(5e6/(K*2^K));
end

function rate = nomaFairRate(g,rho)
% max-min NOMA rate of eq. (45) as placement objective
rate = nomaExact(stageRates(g,rho));
end

function rate = rsmaFairRate(g,rho)
% t* of eq. (33) as placement objective
rate = rsmaExact(stageRates(g,rho));
end

%% ===== Statistics =====

function ratio = energyRatio(g)
e = sum(abs(g).^2,3);
ratio = median(max(e,[],2)./min(e,[],2));
end

function [low,high] = wilsonInterval(successes,n)
z = 1.95996398454005;
q = successes/n;
center = (q+z^2/(2*n))/(1+z^2/n);
radius = z*sqrt(q.*(1-q)/n+z^2/(4*n^2))/(1+z^2/n);
low = max(0,center-radius);
high = min(1,center+radius);
end

function half = confidence95(x)
half = 1.95996398454005*std(x,0,1)/sqrt(size(x,1));
end

%% ===== Plotting and printing =====

function style = schemeStyle(name)
switch name
    case 'TDMA',      style = {'-o',[0.23 0.23 0.23],'TDMA'};
    case 'WDMA',      style = {'-s',[0 0.4470 0.7410],'WDMA (single feed)'};
    case 'WDMA-MMSE', style = {'--v',[0.4660 0.6740 0.1880],'WDMA (all-feed MMSE)'};
    case 'NOMA',      style = {'-^',[0.9290 0.6940 0.1250],'NOMA (MMSE-SIC)'};
    case 'RSMA2',     style = {'--p',[0.4940 0.1840 0.5560],'Two-sub-stream RSMA'};
    case 'RSMA',      style = {'-d',[0.8500 0.3250 0.0980],'Generalized RSMA (ideal)'};
    otherwise,        error('PASS:UnknownScheme','Unknown scheme %s.',name);
end
end

function h = plotScheme(name,x,y)
s = schemeStyle(name);
h = plot(x,y,s{1},'Color',s{2},'MarkerFaceColor',s{2},'MarkerSize',6.5,'LineWidth',1.5,'DisplayName',s{3});
end

function labelBars(h,format,angle,top)
if nargin<3, angle = 0; end
if angle==0, align = {'center','bottom'}; gap = ''; else, align = {'left','middle'}; gap = ' '; end
for i = 1:numel(h)
    y = h(i).YEndPoints;
    if nargin>3, y = max(y,reshape(top,1,[])); end
    text(h(i).XEndPoints,y,compose([gap format],h(i).YData),'Rotation',angle, ...
        'HorizontalAlignment',align{1},'VerticalAlignment',align{2},'FontSize',10-2*(angle>0));
end
end

function fillMarkers(h,names)
if nargin>1
    for i = 1:numel(h), style = schemeStyle(names{i}); set(h(i),'Color',style{2}); end
end
for i = 1:numel(h), set(h(i),'MarkerSize',6.5,'MarkerFaceColor',get(h(i),'Color')); end
end

function setPowerAxis(grid_dBm)
grid on; xlim([min(grid_dBm) max(grid_dBm)]); xticks(grid_dBm);
xlabel('Transmit power per user (dBm)');
end

function squarePanels(f)
set(findobj(f,'Type','axes'),'PlotBoxAspectRatio',[1 1 1]);
set(f,'Units','centimeters','Position',[2 2 18 9]);
drawnow;
end

function saveFigure(f,name,cfg)
file = fullfile(cfg.OutputDirectory,'figures',name);
for ax = findobj(f,'Type','axes').', ax.Toolbar.Visible = 'off'; end
exportgraphics(f,[file '.png'],'Resolution',300);
exportgraphics(f,[file '.pdf'],'ContentType','vector');
fprintf('Saved %s.png and .pdf\n',name);
end

function printTable(rowLabel,rows,names,values)
fprintf('%12s',rowLabel); fprintf('%13s',names{:}); fprintf('\n');
for i = 1:numel(rows), fprintf('%12g',rows(i)); fprintf('%13.5g',values(i,:)); fprintf('\n'); end
end
