%% Etapa 3 - Item (a): discretizacao por ZOH
clear; clc; close all;
format long g;

G = tf([0.2 0.02], [1 0.6 0.02]);
T1 = 0.05; % min
T2 = 1;    % min
G1 = c2d(G, T1, 'zoh');
G2 = c2d(G, T2, 'zoh');

fprintf('Planta continua:\n');
disp(G);
F = feedback(20*G, 1);
fprintf('Banda passante de MF (Kp = 20): %.6f rad/min\n', bandwidth(F));
fprintf('Polos de MF analogica:\n');
disp(pole(F));

T = [T1 T2];
Gd = {G1, G2};
for i = 1:2
    fprintf('\nT = %.2f min\n', T(i));
    disp(Gd{i});
    [b,a] = tfdata(Gd{i}, 'v');
    fprintf('Numerador: '); fprintf('%.10f ', b); fprintf('\n');
    fprintf('Denominador: '); fprintf('%.10f ', a); fprintf('\n');
    fprintf('Polos: '); fprintf('%.8f ', pole(Gd{i})); fprintf('\n');
    fprintf('Zero: %.8f\n', zero(Gd{i}));
    fprintf('Ganho estatico: %.8f\n', dcgain(Gd{i}));
end

% Degrau de entrada de 10 mg/min, com condicoes iniciais nulas.
U = 10;
tFinal = 120;
t = (0:0.01:tFinal)';
t1 = (0:T1:tFinal)';
t2 = (0:T2:tFinal)';
y = step(U*G,t);
y1 = step(U*G1,t1);
y2 = step(U*G2,t2);

% Verifica a equivalencia nos instantes de amostragem.
yc1 = step(U*G,t1);
yc2 = step(U*G,t2);
fprintf('\nErro maximo nas amostras (T = 0.05): %.3e mg/L\n', max(abs(yc1-y1)));
fprintf('Erro maximo nas amostras (T = 1): %.3e mg/L\n', max(abs(yc2-y2)));

% A saida da planta nao e mantida pelo ZOH; os marcadores representam amostras.
fig = figure('Color','w','Position',[100 100 1050 720]);
tl = tiledlayout(fig,2,1,'TileSpacing','compact','Padding','compact');
title(tl,'Resposta ao degrau: sistema continuo e discretizado');
for i = 1:2
    ax = nexttile(tl);
    plot(ax,t,y,'k-','LineWidth',1.5); hold(ax,'on');
    plot(ax,t1,y1,'b.','MarkerSize',5);
    plot(ax,t2,y2,'ro','MarkerSize',4,'LineWidth',0.8);
    grid(ax,'on'); box(ax,'on');
    xlabel(ax,'Tempo [min]'); ylabel(ax,'Concentracao [mg/L]');
    legend(ax,'Continuo','ZOH: T = 0,05 min','ZOH: T = 1 min','Location','southeast');
    if i == 1
        title(ax,'Resposta completa'); xlim(ax,[0 tFinal]);
    else
        title(ax,'Detalhe dos primeiros minutos'); xlim(ax,[0 5]);
    end
end
exportgraphics(tl,'figura1_continuo_discreto.png','Resolution',180);
