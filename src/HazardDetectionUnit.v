module HazardDetectionUnit (
    input [4:0] idex_rs1,
    input [4:0] idex_rs2,
    input [4:0] exmem_rd,
    input [6:0] idex_op,
    input [6:0] exmem_op,
    output reg stall
);

    localparam LW = 7'b000_0011;

    always @(*) begin
        // Se a instrução anterior foi um Load e a atual precisa do resultado em EX
        if (idex_op == LW && (idex_rs1 == idex_rs1 || idex_rs2 == idex_rs2)) begin
            stall = 1'b1;
        end else begin
            stall = 1'b0;
        end
    end
endmodule