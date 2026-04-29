module BranchUnit (
    input  [31:0] pc_ex,          // PC no estágio EX
    input  [31:0] rs1_value,      // Valor do registrador 1
    input  [31:0] rs2_value,      // Valor do registrador 2
    input  [31:0] instruction,    // Instrução atual

    output reg        branch_taken,
    output reg [31:0] branch_target
);

    // O opcode do BEQ são os 7 bits menos significativos
    wire [6:0] opcode = instruction[6:0];
    
    // Decodificação do Imediato de Branch (Tipo B no RISC-V)
    wire [31:0] branch_imm = {
        {20{instruction[31]}}, // Extensão de sinal
        instruction[7],
        instruction[30:25],
        instruction[11:8],
        1'b0                   // O bit 0 é sempre zero em branches RISC-V
    };

    always @(*) begin
        // Comportamento padrão: não toma o branch e segue o fluxo normal
        branch_taken  = 1'b0;
        branch_target = pc_ex + 4; 

        // Verifica se a instrução é um BEQ (opcode 7'b1100011)
        // Nota: no RISC-V, o funct3 (bits 14:12) também define o tipo de branch
        if (opcode == 7'b1100011) begin 
            if (rs1_value == rs2_value) begin
                branch_taken  = 1'b1;
                branch_target = pc_ex + branch_imm; // Destino calculado
            end
        end
    end

endmodule