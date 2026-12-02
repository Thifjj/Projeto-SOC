module registrador_n_bits #(
	parameter int N = 32
)(
  input logic [N-1:0] i_a,
  input logic i_write, i_read, i_enable, i_clk, i_rst,
  output logic [N-1:0] o_out
);
  logic [N-1:0] s_out;
  always_ff @(posedge i_clk, negedge i_rst) begin
    if (i_rst == 1'b0) begin
      s_out <= 1'b0;
      o_out <= 1'b0;
    end else if (i_enable == 1'b1) begin
      if (i_write == 1'b1) begin
          s_out <= i_a;
      end
      if (i_read == 1'b1) begin
      	if (i_write == 1'b1) begin
          o_out <= i_a;
        end
        else begin
        o_out <= s_out;
        end
      end
    end
  end
endmodule
