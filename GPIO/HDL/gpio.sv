module gpio#(
  //N = Numero de pinos disponiveis na placa
  // ARCH = definido pela arquitetura utilizada 32 
  parameter int N=16, ARCH = 32
)(
  input logic i_clk, i_rst,
  //valores recebidos do processador/controlador
  input logic i_we, i_re,
  //escolhe o registrador se OUT, IN, DIR
  input logic [1:0]i_addr,
  input logic [ARCH-1:0] i_wdata,
  //sinais vindo de pino fisico
  input logic [N-1:0]i_pin_data,
  //SAIDAS
  output logic [N-1:0]o_pin_data,
  output logic [N-1:0]o_pin_en,
  output logic [ARCH-1:0]o_rdata
);
  // esses 3 sinais viram 3 registradores
  logic [N-1:0] s_out, s_dir, s_in, s_sync_in;
  
  localparam logic [1:0] ADDR_OUT = 2'd0;
  localparam logic [1:0] ADDR_IN  = 2'd1;
  localparam logic [1:0] ADDR_DIR = 2'd2;
  
  // Escrita nos registradores OUT e DIR
  always_ff@(posedge i_clk, negedge i_rst)begin
    if(i_rst == 1'b0) begin
      s_out <= '0;
      s_dir <= '0;
    end else if (i_we == 1'b1) begin
      case (i_addr)
        ADDR_OUT : s_out <= i_wdata[N-1:0];
        ADDR_DIR : s_dir <= i_wdata[N-1:0];
        default: ;
      endcase
    end
  end
  //Escrita no registrador IN
    always_ff @(posedge i_clk) begin
    s_sync_in <= i_pin_data;
    s_in <= s_sync_in;
  end
  
  //Leitura dos registradores
  always_comb begin
    o_rdata = '0;
    if(i_re == 1'b1) begin
      case (i_addr)
        ADDR_OUT : o_rdata = s_out;
        ADDR_DIR : o_rdata = s_dir;
        ADDR_IN : o_rdata[N-1:0] = s_in;
      endcase
    end
  end
  
  assign o_pin_data = s_out;
  assign o_pin_en = s_dir;
endmodule
  