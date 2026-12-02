module tb;
  logic [31:0] i_a;
  logic        i_write, i_read, i_enable, i_clk, i_rst;
  logic [31:0] o_out;

  registrador_n_bits #(.N(32)) dut (.*);

  initial i_clk = 0;
  always #5 i_clk = ~i_clk;

  initial begin
    $dumpfile("dump.vcd");
    $dumpvars(1, tb);

    // reset
    i_rst = 0; i_enable = 0; i_write = 0; i_read = 0; i_a = 32'h0000_0000; #12;
    i_rst = 1; #10;

    // escreve 0xDEADBEEF com enable
    i_enable = 1; i_a = 32'hDEAD_BEEF; i_write = 1; #10;
    i_write = 0; #10;

    // lê: o_out deve virar DEADBEEF
    i_read = 1; #10;
    i_read = 0; #10;

    // enable=0: tenta escrever 0x12345678, nada deve mudar
    i_enable = 0; i_a = 32'h1234_5678; i_write = 1; #10;
    i_write = 0; i_enable = 1; i_read = 1; #10;   // lê: continua DEADBEEF
    i_read = 0; #10;

    // write e read juntos: o_out já recebe o valor novo (12345678)
    i_a = 32'h1234_5678; i_write = 1; i_read = 1; #10;
    i_write = 0; i_read = 0; #10;

    // lê de novo: s_out guardou 12345678
    i_read = 1; #10;
    i_read = 0; #10;

    // reset no meio: tudo volta a zero
    i_rst = 0; #10;
    i_rst = 1; #10;

    $finish;
  end
endmodule