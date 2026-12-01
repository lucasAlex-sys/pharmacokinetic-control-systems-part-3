# Sistemas de Controle — Etapa 3

Trabalho prático da disciplina de Sistemas de Controle do curso de Engenharia de Computação do CEFET-MG.

## Objetivo

Analisar o comportamento de um modelo farmacocinético de dois compartimentos utilizando sistemas de controle em tempo discreto em malha fechada, dando continuidade ao modelo desenvolvido nas etapas anteriores do trabalho.

## Modelo do sistema

O sistema representa a distribuição de um fármaco entre o compartimento central (plasma) e o compartimento periférico (tecidos).

- **Entrada:** taxa de infusão intravenosa (mg/min).
- **Saída:** concentração plasmática do fármaco (mg/L).
- **Referência em malha fechada:** 10 mg/L.

## Etapas desenvolvidas

- Obtenção da função de transferência pulsada utilizando o segurador de ordem zero (ZOH).
- Comparação entre sistemas contínuos e discretizados.
- Comparação entre controle analógico e digital para períodos de amostragem de 0,05 e 1 minuto e ganhos proporcionais de 5, 10 e 20.
- Análise de estabilidade pelo critério de Routh-Hurwitz com transformação bilinear.
- Projeto de controlador proporcional pelo critério de erro em regime permanente.
- Projeto de controladores digitais P, PI e PID utilizando a função `pidtune`.
- Projeto de controlador proporcional pelo método do lugar das raízes.
- Projeto dos controladores deadbeat e Dahlin.
- Simulação e comparação do desempenho dos controladores.

## Métricas de desempenho

- ERP — Erro em regime permanente.
- Mp — Sobressinal máximo.
- ts — Tempo de acomodação.
- ISE — Integral do erro quadrático.
- IAE — Integral do erro absoluto.
- ITAE — Integral do erro absoluto ponderado pelo tempo.
- Esforço de controle.
- Ação de controle inicial e máxima.

## Tecnologias e requisitos

- MATLAB / MATLAB Online.
- Control System Toolbox.
- Symbolic Math Toolbox (opcional).

## Execução

Abra o arquivo `pratica3_malha_fechada_discreto.m` no MATLAB e execute o script.

O código está organizado em seções correspondentes aos itens do trabalho, permitindo a execução completa ou por etapas utilizando a opção **Run Section**.

Os resultados numéricos são apresentados no Command Window, e os gráficos são gerados durante a execução.

## Etapas anteriores

- [Etapa 1 — Modelagem e análise do sistema](https://github.com/LucasAlex-sys/pharmacokinetic-control-systems)
- [Etapa 2 — Sistemas de controle de tempo contínuo em malha fechada](https://github.com/lucasAlex-sys/pharmacokinetic-control-systems-part-2)

## Autores

- Lucas Alexsanderson da Fonseca
- Tiago Daniel Justino Passos
- Mariana Gurgel Ferreira

## Informações acadêmicas

**Instituição:** CEFET-MG  
**Departamento:** Departamento de Computação (DECOM)  
**Disciplina:** Sistemas de Controle  
**Professor:** Dr. Tales Argolo Jesus  
**Semestre:** 2026/2
