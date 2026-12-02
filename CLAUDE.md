# Regras de estudo de SystemVerilog (Thiago)

- Objetivo: aprender SystemVerilog e protocolos (FIFO, UART, AXI-Lite, SPI) rumo a um SoC na ZCU104. Por enquanto sem placa: só código e simulação no xsim (Vivado 2022.2, `make sim`).
- ANTES de cada projeto novo: (1) explicação de como o bloco/protocolo funciona, (2) uma imagem/diagrama da arquitetura (blocos, sinais, FSM, diagrama de tempo) salva em docs/ do exercício, (3) a especificação de portas e os casos de teste esperados.
- O Thiago escreve TODO o SystemVerilog (RTL e testbench) sozinho. Claude NÃO entrega código pronto nem trechos que resolvam o exercício; só explica conceitos, responde dúvidas, dá dicas e revisa o código dele (apontando o erro e o porquê).
- Testbench self-checking (task check, contador de erros), escrito antes ou junto do RTL.
- Estilo: sem operador ternário (if/else e case); reset assíncrono ativo baixo `always_ff @(posedge i_clk, negedge i_rst)`; prefixos i_ entrada, o_ saída, s_ sinal interno; o módulo registrador_n_bits não pode ser modificado.
- Estrutura: uma pasta por exercício NN_nome/ com rtl/, tb/ e docs/. Não instalar nada no sistema sem pedir.
- Respostas em português.
