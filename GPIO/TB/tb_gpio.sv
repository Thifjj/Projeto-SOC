module tb;
  parameter int N = 16, ARCH = 32;
  logic            i_clk, i_rst, i_we, i_re;
  logic [1:0]      i_addr;
  logic [ARCH-1:0] i_wdata;
  logic [N-1:0]    i_pin_data;
  logic [N-1:0]    o_pin_data;
  logic [N-1:0]    o_pin_en;
  logic [ARCH-1:0] o_rdata;
  int erros;

  localparam logic [1:0] ADDR_OUT = 2'd0;
  localparam logic [1:0] ADDR_IN  = 2'd1;
  localparam logic [1:0] ADDR_DIR = 2'd2;

  gpio #(.N(N), .ARCH(ARCH)) dut (.*);

  initial i_clk = 0;
  always #5 i_clk = ~i_clk;

  task check(input int id, input logic [31:0] obtido, input logic [31:0] esperado);
    if (obtido !== esperado) begin
      erros++;
      $display("ERRO %0d: obtido %h, esperado %h (t=%0t)", id, obtido, esperado, $time);
    end
  endtask

  // escreve num registrador: seta na descida, o DUT grava na subida
  task escreve(input logic [1:0] addr, input logic [31:0] dado);
    @(negedge i_clk);
    i_we = 1; i_addr = addr; i_wdata = dado;
    @(negedge i_clk);
    i_we = 0;
  endtask

  // le um registrador: leitura combinacional, basta esperar o sinal assentar
  task le(input logic [1:0] addr);
    i_re = 1; i_addr = addr;
    #1;
  endtask

  initial begin
    $dumpfile("dump.vcd");
    $dumpvars(1, tb);
    erros = 0;

    // reset
    i_rst = 0; i_we = 0; i_re = 0; i_addr = 0; i_wdata = 0; i_pin_data = 0;
    #12;

    // 1) reset: tudo entrada e saida zerada
    check(1, o_pin_en,   '0);
    check(2, o_pin_data, '0);
    i_rst = 1;

    // 2) escrita no DIR aparece em o_pin_en
    escreve(ADDR_DIR, 32'h0000_00F3);
    check(3, o_pin_en, 16'h00F3);

    // 3) escrita no OUT aparece em o_pin_data
    escreve(ADDR_OUT, 32'h0000_A5A5);
    check(4, o_pin_data, 16'hA5A5);

    // 4) readback de OUT e DIR
    le(ADDR_OUT); check(5, o_rdata, 32'h0000_A5A5);
    le(ADDR_DIR); check(6, o_rdata, 32'h0000_00F3);
    i_re = 0;

    // 5) bits de cima: escreve 1 em tudo, le de volta so os N de baixo (WI / RAZ)
    escreve(ADDR_OUT, 32'hFFFF_FFFF);
    le(ADDR_OUT); check(7, o_rdata, 32'h0000_FFFF);
    i_re = 0;

    // 6) IN atrasado 2 ciclos pelo sincronizador
    @(negedge i_clk);
    i_pin_data = 16'h0010;              // "aperta o botao" do pino 4
    le(ADDR_IN);  check(8,  o_rdata, 32'h0); // mesmo ciclo: nada
    @(negedge i_clk);                    // passou 1 subida: so o FF1 pegou
    #1;           check(9,  o_rdata, 32'h0);
    @(negedge i_clk);                    // passou 2 subidas: chegou no s_in
    #1;           check(10, o_rdata, 32'h0000_0010);
    i_re = 0;

    // 7) i_we = 0: i_wdata nao altera nada
    @(negedge i_clk);
    i_we = 0; i_addr = ADDR_DIR; i_wdata = 32'h0000_1234;
    @(negedge i_clk);
    check(11, o_pin_en,   16'h00F3);
    check(12, o_pin_data, 16'hFFFF);

    // 8) i_re = 0: o_rdata fica em zero em qualquer endereco
    i_re = 0;
    i_addr = ADDR_OUT; #1; check(13, o_rdata, 32'h0);
    i_addr = ADDR_DIR; #1; check(14, o_rdata, 32'h0);
    i_addr = ADDR_IN;  #1; check(15, o_rdata, 32'h0);

    #10;
    if (erros == 0) $display("PASSOU: todos os testes");
    else            $display("FALHOU: %0d erros", erros);
    $finish;
  end
endmodule