module tb;
  logic        i_clk, i_rst, i_we;
  logic [4:0]  i_waddr, i_raddr1, i_raddr2;
  logic [31:0] i_wdata;
  logic [31:0] o_rdata1, o_rdata2;
  int erros;

  reg_file dut (.*);

  initial i_clk = 0;
  always #5 i_clk = ~i_clk;

  task check(input int id, input logic [31:0] obtido, input logic [31:0] esperado);
    if (obtido !== esperado) begin
      erros++;
      $display("ERRO %0d: obtido %h, esperado %h", id, obtido, esperado);
    end
  endtask

  initial begin
    $dumpfile("dump.vcd");
    $dumpvars(1, tb);
    erros = 0;

    // reset
    i_rst = 0; i_we = 0; i_waddr = 0; i_wdata = 0; i_raddr1 = 0; i_raddr2 = 0; #12;
    i_rst = 1;

    // 1) escreve x1..x31 com 32'h1000_0000 + indice
    for (int i = 1; i < 32; i++) begin
      @(negedge i_clk);
      i_we = 1; i_waddr = i[4:0]; i_wdata = 32'h1000_0000 + i;
    end
    @(negedge i_clk);
    i_we = 0;

    // 2) lê x1..x31 (porta 1) e x31..x1 (porta 2); o dado vem 1 ciclo depois
    for (int i = 1; i < 32; i++) begin
      i_raddr1 = i[4:0]; i_raddr2 = 5'(32 - i);
      @(negedge i_clk);
      check(1, o_rdata1, 32'h1000_0000 + i);
      check(2, o_rdata2, 32'h1000_0000 + (32 - i));
    end

    // 3) x0: tentativa de escrita não altera, leitura devolve 0
    i_we = 1; i_waddr = 5'd0; i_wdata = 32'hDEAD_BEEF; i_raddr1 = 5'd0; i_raddr2 = 5'd0;
    @(negedge i_clk);
    check(3, o_rdata1, 32'h0);
    check(4, o_rdata2, 32'h0);

    // 4) write-through: escreve e lê o mesmo registrador no mesmo ciclo
    i_we = 1; i_waddr = 5'd5; i_wdata = 32'hA5A5_A5A5; i_raddr1 = 5'd5; i_raddr2 = 5'd5;
    @(negedge i_clk);
    check(5, o_rdata1, 32'hA5A5_A5A5);
    check(6, o_rdata2, 32'hA5A5_A5A5);
    i_we = 0;
    @(negedge i_clk);
    check(7, o_rdata1, 32'hA5A5_A5A5);   // ficou guardado

    // 5) i_we = 0: nada é escrito
    i_we = 0; i_waddr = 5'd7; i_wdata = 32'hFFFF_FFFF; i_raddr1 = 5'd7; i_raddr2 = 5'd7;
    @(negedge i_clk);
    check(8, o_rdata1, 32'h1000_0007);
    check(9, o_rdata2, 32'h1000_0007);

    // 6) portas lendo registradores diferentes ao mesmo tempo
    i_raddr1 = 5'd10; i_raddr2 = 5'd20;
    @(negedge i_clk);
    check(10, o_rdata1, 32'h1000_000A);
    check(11, o_rdata2, 32'h1000_0014);

    // 7) uma escrita e duas leituras no mesmo ciclo (registradores diferentes)
    i_we = 1; i_waddr = 5'd15; i_wdata = 32'hCAFE_0015; i_raddr1 = 5'd10; i_raddr2 = 5'd20;
    @(negedge i_clk);
    check(12, o_rdata1, 32'h1000_000A);
    check(13, o_rdata2, 32'h1000_0014);
    i_we = 0; i_raddr1 = 5'd15; i_raddr2 = 5'd15;
    @(negedge i_clk);
    check(14, o_rdata1, 32'hCAFE_0015);  // x15 foi escrito
    check(15, o_rdata2, 32'hCAFE_0015);

    #10;
    if (erros == 0) $display("PASSOU: todos os testes");
    else            $display("FALHOU: %0d erros", erros);
    $finish;
  end
endmodule