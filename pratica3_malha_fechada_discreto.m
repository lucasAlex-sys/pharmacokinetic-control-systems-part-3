%% =====================================================================
%  Etapa 3 – Sistemas de controle de tempo discreto em malha fechada
%  Sistema: modelo farmacocinético de dois compartimentos (Etapa 1)
%  CEFET-MG / DECOM – Sistemas de Controle
%
%  Requer: Control System Toolbox (tf, c2d, pidtune, rlocus, lsim, ...)
%  Opcional: Symbolic Math Toolbox (tabela de Routh simbólica no plano w)
%
%  Unidades: tempo em min, u em mg/min, y em mg/L
%  O script está dividido em seções (%%). Use "Run Section" (Ctrl+Enter)
%  para rodar item por item.
%% =====================================================================
clear; clc; close all;

%% ---------------- 0. Planta e parâmetros gerais ----------------------
k10 = 0.20;  k12 = 0.30;  k21 = 0.10;  V1 = 5;
A = [-(k10+k12)  k21;  k12  -k21];
B = [1; 0];   C = [1/V1 0];   D = 0;
G = tf(ss(A,B,C,D));            % G(s) = (0.2 s + 0.02)/(s^2 + 0.6 s + 0.02)

T1 = 0.05;      % período de amostragem adequado  [min]
T2 = 1;         % período de amostragem mal escolhido [min]
r0 = 10;        % degrau de referência [mg/L]
tf_sim = 60;    % horizonte de simulação [min]
nsub = 20;      % subamostras por período (para ver a saída entre amostras)

%% ======================================================================
%  (a) Função de transferência pulsada e comparação contínuo x discreto
%% ======================================================================
fprintf('==== (a) FTP ====\n');
Gz1 = c2d(G,T1,'zoh');
Gz2 = c2d(G,T2,'zoh');
fprintf('T = %.2f min:', T1); Gz1
fprintf('Polos: '); disp(pole(Gz1).'); fprintf('Zero: '); disp(zero(Gz1).');
fprintf('Ganho estático G(1) = %.4f\n', dcgain(Gz1));
fprintf('T = %.2f min:', T2); Gz2
fprintf('Polos: '); disp(pole(Gz2).'); fprintf('Zero: '); disp(zero(Gz2).');

% Verificação: polos discretos = exp(polos contínuos * T)
fprintf('exp(p*T1) = '); disp(exp(pole(G)*T1).');

figure('Name','(a) Contínuo x discreto');
u_deg = 10;  % degrau de 10 mg/min
subplot(1,2,1);
[yc,tc] = step(u_deg*G, tf_sim);  [yd,td] = step(u_deg*Gz1, tf_sim);
plot(tc,yc,'b','LineWidth',1.4); hold on; stairs(td,yd,'r','LineWidth',1.1);
grid on; title(sprintf('T = %.2f min',T1)); xlabel('t [min]'); ylabel('y [mg/L]');
legend('G(s)','G(z)','Location','southeast');
subplot(1,2,2);
[yd,td] = step(u_deg*Gz2, tf_sim);
plot(tc,yc,'b','LineWidth',1.4); hold on; stairs(td,yd,'r','LineWidth',1.1);
grid on; title(sprintf('T = %.0f min',T2)); xlabel('t [min]');
legend('G(s)','G(z)','Location','southeast');
sgtitle('Resposta ao degrau de 10 mg/min: contínuo x discretizado');

%% ======================================================================
%  (b) e (c) Controle analógico x digital – 2 valores de T, 3 valores de Kp
%% ======================================================================
fprintf('\n==== (b)/(c) Analógico x digital ====\n');
% Alternativa: montar o mesmo diagrama no Simulink, como visto em sala
% (malha analógica com Gain + Transfer Fcn; malha digital com
%  Zero-Order Hold + Gain amostrado + Transfer Fcn).
Kp_lista = [5 10 20];
T_lista  = [T1 T2];
tfig = 30;   % janela dos gráficos [min]

for T = T_lista
    Gz = c2d(G,T,'zoh');
    figure('Name',sprintf('(b/c) T = %g min',T));
    for i = 1:numel(Kp_lista)
        Kp = Kp_lista(i);
        % --- analógico
        t  = (0:T/nsub:tfig)';
        ya = lsim(feedback(Kp*G,1), r0*ones(size(t)), t);
        ua = lsim(feedback(Kp,G),   r0*ones(size(t)), t);
        % --- digital (controlador amostrado + ZOH + planta contínua)
        [th,yh,uh,tk,yk] = sim_hibrido(G, tf(Kp,1,T), T, r0, tfig, nsub);
        polosMF = pole(feedback(Kp*Gz,1));
        fprintf('T = %5.2f | Kp = %2d | polos MF digital: %s | |z|max = %.4f\n', ...
                T, Kp, mat2str(polosMF.',5), max(abs(polosMF)));

        subplot(numel(Kp_lista),2,2*i-1);
        plot(t,ya,'b','LineWidth',1.3); hold on;
        plot(th,yh,'r','LineWidth',1.1); plot(tk,yk,'r.','MarkerSize',6);
        yline(r0,'k--'); grid on; ylabel('y [mg/L]');
        title(sprintf('Saída – K_p = %d',Kp));
        ylim([max(-3*r0,min([0; yh])) min(5*r0,max(1.3*r0,max(yh)))]);   % limita a escala nos casos instáveis
        if i==1, legend('analógico','digital','amostras','Location','best'); end

        subplot(numel(Kp_lista),2,2*i);
        plot(t,ua,'b','LineWidth',1.3); hold on;
        stairs(th,uh,'r','LineWidth',1.1); grid on; ylabel('u [mg/min]');
        title(sprintf('Ação de controle – K_p = %d',Kp));
        lim = max(abs([ua; uh(abs(uh)<1e4)])); ylim([-1.1*lim 1.1*lim]);
    end
    xlabel('t [min]');
    sgtitle(sprintf('Controle analógico x digital – T = %g min',T));
end

%% ======================================================================
%  (d) Controlador proporcional por critério de ERP + Routh no plano w
%% ======================================================================
fprintf('\n==== (d) Proporcional por ERP ====\n');
erro_max = 0.05;
Kp_min = (1/erro_max - 1)/dcgain(Gz1);
fprintf('Sistema tipo 0 -> erro de posição. Kp > %.2f\n', Kp_min);

for T = T_lista
    Gz = c2d(G,T,'zoh');
    [num,den] = tfdata(Gz,'v');           % num = [0 b1 b0], den = [1 a1 a0]
    b1 = num(2); b0 = num(3); a1 = den(2); a0 = den(3);

    % Transformação bilinear z = (1+w)/(1-w):
    %   w^2: (1 - a1 + a0) - Kp (b1 - b0)
    %   w^1: 2[(1 - a0) - Kp b0]
    %   w^0: (1 + a1 + a0)(1 + Kp)
    Kp_max = (1 - a1 + a0)/(b1 - b0);
    fprintf('T = %5.2f min: Kp_max (Routh no plano w) = %.4f\n', T, Kp_max);

    % Conferência numérica com Kp = 20
    Kp = 20;
    pw = [(1-a1+a0) - Kp*(b1-b0), 2*((1-a0) - Kp*b0), (1+a1+a0)*(1+Kp)];
    RT = routh_table(pw);
    fprintf('   Kp = 20 -> 1ª coluna de Routh: %s -> %s\n', mat2str(RT(:,1).',5), ...
            ternario(all(RT(:,1)>0),'ESTÁVEL','INSTÁVEL'));

    if Kp_max <= Kp_min
        fprintf('   Projeto inviável. Erro mínimo (no limite de estabilidade): %.4f\n', ...
                1/(1+Kp_max));
    end
end

% Versão simbólica (opcional)
try
    syms Kp_s w real
    Gz = Gz1; [num,den] = tfdata(Gz,'v');
    zw = (1+w)/(1-w);
    Pw = simplify(expand((zw^2 + (den(2)+Kp_s*num(2))*zw + (den(3)+Kp_s*num(3)))*(1-w)^2));
    cw = coeffs(collect(Pw,w),w,'All');
    disp('Polinômio característico no plano w (T = T1):'); disp(vpa(cw,6));
catch
    disp('(Symbolic Math Toolbox indisponível – usando só a verificação numérica)');
end

Kp_d = 20;
C_P20 = tf(Kp_d,1,T1);
fprintf('Kp = %d, T = %.2f: e_ss = %.4f | polos MF: %s\n', Kp_d, T1, ...
        1/(1+Kp_d), mat2str(pole(feedback(Kp_d*Gz1,1)).',5));

%% ======================================================================
%  (e) Controladores P, PI e PID digitais (PID Tuner)
%% ======================================================================
fprintf('\n==== (e) PID Tuner (digital) ====\n');
% Para ajustar interativamente:  pidTuner(Gz1,'PID')
wc   = 1;                                   % rad/min (mesmo critério da Etapa 2)
opts = pidtuneOptions('PhaseMargin',60);
Cz_P   = pidtune(Gz1,'P'   ,wc,opts);
Cz_PI  = pidtune(Gz1,'PI'  ,wc,opts);
Cz_PID = pidtune(Gz1,'PIDF',wc,opts);
ctrlE = {Cz_P,Cz_PI,Cz_PID};  nomE = {'P','PI','PID'};
for i = 1:3
    [~,PM,~,Wcp] = margin(ctrlE{i}*Gz1);
    fprintf('%-4s: Kp=%9.4f  Ki=%9.4f  Kd=%9.4f  Tf=%9.4f | MF=%5.1f°  wc=%6.3f rad/min\n', ...
        nomE{i}, ctrlE{i}.Kp, ctrlE{i}.Ki, ctrlE{i}.Kd, ctrlE{i}.Tf, PM, Wcp);
end

%% ======================================================================
%  (f) Controlador proporcional via lugar das raízes (plano z)
%% ======================================================================
fprintf('\n==== (f) LGR no plano z ====\n');
figure('Name','(f) LGR discreto');
rlocus(Gz1); zgrid; axis equal; hold on;
th = linspace(0,2*pi,400); plot(cos(th),sin(th),'k:');
Kp_f = 20;
pf = rlocus(Gz1,Kp_f);
plot(real(pf),imag(pf),'rs','MarkerFaceColor','r','MarkerSize',8);
title(sprintf('LGR de K_p G(z), T = %.2f min',T1));
% Zoom na região próxima de z = 1:  xlim([0.7 1.02]); ylim([-0.1 0.1])

[N,Dn] = tfdata(Gz1,'v'); N = N(2:end);
dKdz = conv(polyder(Dn),N) - conv(Dn,polyder(N));
fprintf('Candidatos a ponto de separação: %s\n', mat2str(roots(dKdz).',6));
fprintf('Kp = %d -> polos MF: %s\n', Kp_f, mat2str(pf.',5));
% Alternativa interativa: [Kp_f,polos] = rlocfind(Gz1)

%% ======================================================================
%  (g) Controladores deadbeat e Dahlin
%% ======================================================================
fprintf('\n==== (g) Deadbeat e Dahlin ====\n');
[num,den] = tfdata(Gz1,'v'); b1 = num(2); b0 = num(3);
% D(z) = F/(G(1-F)). Com F = z^-1: D(z) = (z^2 + a1 z + a0)/((z-1)(b1 z + b0))
% (montado diretamente para evitar problemas numéricos de cancelamento)
C_DB = tf(den, conv([1 -1],[b1 b0]), T1);
lambda = 1;                                % constante de tempo desejada [min]
q = exp(-T1/lambda);
C_DH = (1-q)*C_DB;                          % Dahlin (planta sem tempo morto)
fprintf('Deadbeat:'); zpk(C_DB)
fprintf('Dahlin (lambda = %g min, q = %.5f):', lambda, q); zpk(C_DH)
fprintf('u(0) deadbeat = %.1f mg/min | u(0) Dahlin = %.1f mg/min\n', r0/b1, (1-q)*r0/b1);

%% ======================================================================
%  (h) Simulações e métricas de desempenho
%% ======================================================================
fprintf('\n==== (h) Simulações e métricas ====\n');
ctrl = {C_P20, tf(Cz_P), tf(Cz_PI), tf(Cz_PID), C_DB, C_DH};
nome = {'P (K_p = 20)','P (PID Tuner)','PI (PID Tuner)','PID (PID Tuner)','Deadbeat','Dahlin'};
nC = numel(ctrl);
M  = zeros(nC,9);   % [ERP Mp ts ISE IAE ITAE Eu u0 umax]

figY = figure('Name','(h) Saídas');  figU = figure('Name','(h) Ações de controle');
for i = 1:nC
    [t,y,u,tk,yk] = sim_hibrido(G, ctrl{i}, T1, r0, tf_sim, nsub);
    e   = r0 - y;
    yss = mean(y(t > 0.9*tf_sim));
    info = stepinfo(y,t,yss,'SettlingTimeThreshold',0.02);
    M(i,:) = [ (r0-yss)/r0, info.Overshoot, info.SettlingTime, ...
               trapz(t,e.^2), trapz(t,abs(e)), trapz(t,t.*abs(e)), ...
               trapz(t,u.^2), u(1), max(abs(u)) ];

    figure(figY); subplot(3,2,i);
    plot(t,r0*ones(size(t)),'k--',t,y,'b','LineWidth',1.3); hold on;
    plot(tk,yk,'b.','MarkerSize',5); grid on; xlim([0 30]);
    title(nome{i}); ylabel('y [mg/L]'); if i>4, xlabel('t [min]'); end

    figure(figU); subplot(3,2,i);
    stairs(t,u,'r','LineWidth',1.2); grid on; xlim([0 30]);
    title(nome{i}); ylabel('u [mg/min]'); if i>4, xlabel('t [min]'); end
end
sgtitle(figY,sprintf('Referência e variável controlada (T = %.2f min)',T1));
sgtitle(figU,sprintf('Ação de controle (T = %.2f min)',T1));

Tab = array2table(M,'RowNames',nome,'VariableNames', ...
      {'ERP','Mp_pct','ts_2pct_min','ISE','IAE','ITAE','Esforco_u2','u0','u_max'});
disp(Tab);
% writetable(Tab,'metricas_etapa3.csv','WriteRowNames',true);

%% ---------------------- funções auxiliares ----------------------------
function [t,y,u,tk,yk,uk] = sim_hibrido(G, Cz, T, r0, tfinal, nsub)
% Simula a malha digital: amostrador + controlador discreto Cz + ZOH + planta
% contínua G. A planta é integrada com passo T/nsub para mostrar a saída
% entre os instantes de amostragem.
    Gs  = ss(G);
    Gf  = c2d(Gs, T/nsub, 'zoh');          % planta discretizada no passo fino
    Cs  = ss(Cz);
    N   = round(tfinal/T);
    x   = zeros(size(Gs.A,1),1);
    xc  = zeros(size(Cs.A,1),1);
    t   = (0:N*nsub)'*(T/nsub);
    y   = zeros(size(t));  u = zeros(size(t));
    tk  = (0:N-1)'*T; yk = zeros(N,1); uk = zeros(N,1);
    for k = 1:N
        yk(k) = Gs.C*x;                    % amostragem
        e     = r0 - yk(k);
        uk(k) = Cs.C*xc + Cs.D*e;          % lei de controle
        xc    = Cs.A*xc + Cs.B*e;
        for j = 1:nsub                     % ZOH: u constante no período
            idx = (k-1)*nsub + j;
            y(idx) = Gf.C*x;  u(idx) = uk(k);
            x = Gf.A*x + Gf.B*uk(k);
        end
    end
    y(end) = Gf.C*x;  u(end) = uk(end);
end

function RT = routh_table(p)
% Tabela de Routh numérica (coeficientes em ordem decrescente)
    n  = numel(p);  nc = ceil(n/2);
    RT = zeros(n,nc);
    RT(1,1:numel(p(1:2:end))) = p(1:2:end);
    RT(2,1:numel(p(2:2:end))) = p(2:2:end);
    for i = 3:n
        for j = 1:nc-1
            RT(i,j) = (RT(i-1,1)*RT(i-2,j+1) - RT(i-2,1)*RT(i-1,j+1)) / RT(i-1,1);
        end
        if RT(i,1) == 0, RT(i,1) = eps; end
    end
end

function out = ternario(cond,a,b)
    if cond, out = a; else, out = b; end
end
