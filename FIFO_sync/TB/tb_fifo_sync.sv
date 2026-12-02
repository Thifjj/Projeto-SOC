// =============================================================================
// tb_fifo_sync: testbench self-checking da fifo_sync
// Casos: reset, encher ate full, escrita com cheia, ordem FIFO, esvaziar ate
//        empty, leitura com vazia, escrita+leitura juntas (vazia/meio/cheia)
// =============================================================================
module tb_fifo_sync;
  localparam int WIDTH = 8;
  localparam int DEPTH = 4;                 // pequena para chegar rapido em full/empty
  localparam int ADDR_W = $clog2(DEPTH);

  logic              s_clk, s_rst;
  logic              s_we, s_re;
  logic [WIDTH-1:0]  s_wdata, s_rdata;
  logic [ADDR_W:0]   s_count;
  logic              s_empty, s_full;
  int                s_erros;

  fifo_sync #(.WIDTH(WIDTH), .DEPTH(DEPTH)) dut (
    .i_clk(s_clk), .i_rst(s_rst),
    .i_we(s_we), .i_re(s_re), .i_wdata(s_wdata),
    .o_count(s_count), .o_empty(s_empty), .o_full(s_full), .o_rdata(s_rdata)
  );

  // clock de 10 ns
  initial s_clk = 1'b0;
  always #5 s_clk = ~s_clk;

  // compara esperado x obtido e conta erros
  task automatic check(input int esperado, input int obtido, input string nome);
    if (esperado !== obtido) begin
      s_erros++;
      $display("[%0t] ERRO  %-28s esperado=%0d obtido=%0d", $time, nome, esperado, obtido);
    end else begin
      $display("[%0t] ok    %-28s = %0d", $time, nome, obtido);
    end
  endtask

  // aplica we/re/dado por 1 ciclo; sinais mudam 1 ns depois da borda (evita corrida)
  task automatic ciclo(input logic we, input logic re, input logic [WIDTH-1:0] dado);
    s_we    = we;
    s_re    = re;
    s_wdata = dado;
    @(posedge s_clk);
    #1;
    s_we = 1'b0;
    s_re = 1'b0;
  endtask

  initial begin
    s_erros = 0;
    s_we = 1'b0; s_re = 1'b0; s_wdata = '0;

    // 1) reset
    s_rst = 1'b0;
    repeat (2) @(posedge s_clk);
    #1 s_rst = 1'b1;
    check(1, s_empty, "reset: empty");
    check(0, s_full,  "reset: full");
    check(0, s_count, "reset: count");

    // 2) leitura com FIFO vazia: deve ser ignorada
    ciclo(1'b0, 1'b1, '0);
    check(0, s_count, "ler vazia: count");
    check(1, s_empty, "ler vazia: empty");

    // 3) encher ate full (escreve 1, 2, 3, 4)
    for (int i = 1; i <= DEPTH; i++) begin
      ciclo(1'b1, 1'b0, WIDTH'(i));
      check(i, s_count, "enchendo: count");
    end
    check(1, s_full,  "cheia: full");
    check(0, s_empty, "cheia: empty");

    // 4) escrita com FIFO cheia: deve ser ignorada
    ciclo(1'b1, 1'b0, 8'hEE);
    check(DEPTH, s_count, "escrever cheia: count");

    // 5) escrita+leitura juntas com FIFO cheia: so a leitura acontece
    ciclo(1'b1, 1'b1, 8'hEE);
    check(DEPTH-1, s_count, "we+re cheia: count");
    check(1, s_rdata, "we+re cheia: dado (1o)");

    // 6) esvaziar conferindo a ordem (deve sair 2, 3, 4)
    for (int i = 2; i <= DEPTH; i++) begin
      ciclo(1'b0, 1'b1, '0);
      check(i, s_rdata, "ordem FIFO: dado");
    end
    check(0, s_count, "vazia: count");
    check(1, s_empty, "vazia: empty");

    // 7) escrita+leitura juntas com FIFO vazia: so a escrita acontece
    ciclo(1'b1, 1'b1, 8'h55);
    check(1, s_count, "we+re vazia: count");

    // 8) escrita+leitura juntas no meio: count mantem
    ciclo(1'b1, 1'b0, 8'h66);              // agora tem 55, 66
    ciclo(1'b1, 1'b1, 8'h77);              // sai 55, entra 77
    check(2, s_count, "we+re meio: count");
    check(8'h55, s_rdata, "we+re meio: dado");
    ciclo(1'b0, 1'b1, '0);
    check(8'h66, s_rdata, "depois: dado 66");
    ciclo(1'b0, 1'b1, '0);
    check(8'h77, s_rdata, "depois: dado 77");
    check(1, s_empty, "final: empty");

    // resultado
    if (s_erros == 0) begin
      $display("==== PASSOU ====");
    end else begin
      $display("==== FALHOU: %0d erro(s) ====", s_erros);
    end
    $finish;
  end
endmodule
