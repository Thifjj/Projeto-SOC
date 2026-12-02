`include "registrador_n_bits.sv"
module reg_file (
  input logic i_clk, i_rst, i_we,
  input logic [4:0] i_waddr, i_raddr1, i_raddr2,
  input logic [31:0] i_wdata,
  output logic [31:0] o_rdata1, o_rdata2
);
  logic [4:0] s_raddr1, s_raddr2;
  logic [31:0] s_rdata [0:31];
  assign s_rdata[0] = 32'd0;         // x0 fixo em zero
  
always_ff @(posedge i_clk) begin
  s_raddr1 <= i_raddr1;
  s_raddr2 <= i_raddr2;
end
  
  genvar i;
  generate
    for(i = 1; i < 32; i++) begin : gen_regs
      registrador_n_bits #(.N(32)) u_reg (
        .i_a      (i_wdata),
        .i_write  (i_we && (i_waddr == i)),
        .i_read   ((i_raddr1 == i) || (i_raddr2 == i)),
        .i_enable (1'b1),
        .i_clk    (i_clk),
        .i_rst    (i_rst),
        .o_out    (s_rdata[i])
      );
    end
  endgenerate
  assign o_rdata1 = s_rdata[s_raddr1];
  assign o_rdata2 = s_rdata[s_raddr2];
endmodule