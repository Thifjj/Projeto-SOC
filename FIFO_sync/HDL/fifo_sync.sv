// =============================================================================
// fifo_sync: FIFO sincrona (mesmo clock para escrita e leitura)
// - Primeiro dado que entra e o primeiro que sai (First In, First Out)
// - Memoria circular de DEPTH posicoes, com ponteiros de escrita e leitura
// - Contador de ocupacao (s_count) gera as flags de cheio e vazio
// - Leitura registrada: o_rdata fica valido 1 ciclo depois de i_re
// =============================================================================
module fifo_sync#(
// Criterios de escolha:
// WIDTH: largura do dado de quem usa a FIFO (UART=8, CPU RV32=32),
//        mais os bits extras que viajarem junto (flag, erro).
// DEPTH: pior rajada de escritas menos o que o leitor consome nesse
 parameter int WIDTH=8, DEPTH=16,
 localparam int ADDR_W = $clog2(DEPTH)    // bits dos ponteiros: enderecam 0..DEPTH-1
)(
input logic i_clk, i_rst,                 // clock e reset assincrono ativo baixo
input logic i_we, i_re,                   // write enable / read enable
input logic [WIDTH-1:0] i_wdata,          // dado a ser escrito
output logic [ADDR_W:0]o_count,           // quantos dados guardados (0..DEPTH)
output logic o_empty, o_full,             // flags: vazia / cheia
output logic [WIDTH-1:0] o_rdata          // dado lido (registrado)
);
logic [ADDR_W-1:0] s_wptr, s_rptr;        // proxima posicao a escrever / a ler
logic [ADDR_W:0] s_count;                 // ocupacao: 1 bit a mais que os ponteiros p/ caber DEPTH
logic [WIDTH-1:0] s_mem_fifo [0:DEPTH-1]; // memoria: DEPTH palavras de WIDTH bits

// escrita: ponteiro (com reset)
// so avanca se pediu escrita e a FIFO nao esta cheia
always_ff @(posedge i_clk, negedge i_rst) begin : escrita_ptr
  if (i_rst == 1'b0) begin
    s_wptr <= '0;
  end else if (i_we == 1'b1 && s_count != DEPTH) begin
    s_wptr <= s_wptr + 1'b1;                // da a volta sozinho (ADDR_W bits)
  end
end

// escrita: dado na memoria (sem reset)
// sem reset para a sintese poder usar LUTRAM/BRAM; o conteudo inicial nao
// importa, pois ponteiros e contador zerados ja indicam FIFO vazia
always_ff @(posedge i_clk) begin : escrita_mem
  if (i_we == 1'b1 && s_count != DEPTH) begin
    s_mem_fifo[s_wptr] <= i_wdata;          // grava na posicao apontada por s_wptr
  end
end

// leitura: (com reset)
// so le se pediu leitura e a FIFO nao esta vazia;
// o dado aparece em o_rdata na borda seguinte (1 ciclo de latencia)
always_ff @(posedge i_clk, negedge i_rst) begin : leitura
  if (i_rst == 1'b0) begin
    s_rptr <= '0;
    o_rdata <= '0;
  end else if (i_re == 1'b1 && s_count != '0) begin
    o_rdata <= s_mem_fifo[s_rptr];          // entrega o dado mais antigo
    s_rptr <= s_rptr + 1'b1;                // da a volta sozinho (ADDR_W bits)
  end
end

// contador
// acompanha o que REALMENTE aconteceu nos blocos de escrita e leitura
always_ff @(posedge i_clk, negedge i_rst) begin : contador
  if (i_rst == 1'b0) begin
    s_count <= '0;
  end else if (i_we == 1'b1 && i_re == 1'b1) begin   // escrita e leitura juntas
    if (s_count == '0) begin
        s_count <= s_count + 1'b1;          // vazia: so a escrita acontece
    end else if (s_count == DEPTH) begin
        s_count <= s_count - 1'b1;          // cheia: so a leitura acontece
    end else 
      s_count <= s_count;                   // meio: entra um, sai um -> mantem
  end else if (i_we == 1'b1 && s_count != DEPTH) begin
    s_count <= s_count + 1'b1;              // so escrita (nao cheia)
  end else if (i_re == 1'b1 && s_count != '0) begin
    s_count <= s_count - 1'b1;              // so leitura (nao vazia)
  end
end

// flags (combinacional): derivadas do contador
always_comb begin : flags
  o_count = s_count;
  o_empty = 1'b0;           // valores padrao: evita latch
  o_full  = 1'b0;
  case (s_count)
    0: begin
      o_empty = 1'b1;       // nenhum dado guardado
    end
    DEPTH: begin
      o_full = 1'b1;        // todas as posicoes ocupadas
    end
    default: ;              // entre 0 e DEPTH: nem cheia nem vazia
  endcase
end


endmodule