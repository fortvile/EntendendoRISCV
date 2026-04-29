module RISCVCPU (
    input clock,
    input reset,
    output reg halt
);

    localparam LW      = 7'b000_0011;
    localparam SW      = 7'b010_0011;
    localparam BEQ     = 7'b110_0011;
    localparam ALUop   = 7'b001_0011;
    localparam HALT_OP = 7'b0001011; 
    localparam NOP     = 32'h0000_0013;

    localparam NO_FORWARD  = 2'b00;
    localparam FROM_MEM    = 2'b01;
    localparam FROM_WB_ALU = 2'b10;
    localparam FROM_WB_LD  = 2'b11;

    reg [31:0] PC;
    reg [31:0] Regs[0:31];
    reg [31:0] IMemory[0:1023];
    reg [31:0] DMemory[0:1023];

    reg [31:0] IFIDIR, IDEXIR, EXMEMIR, MEMWBIR;
    reg [31:0] IFIDPC, IDEXPC;
    reg [31:0] IDEXA, IDEXB, EXMEMB, EXMEMALUOut, MEMWBValue;

    wire [4:0] IFIDrs1 = IFIDIR[19:15];
    wire [4:0] IFIDrs2 = IFIDIR[24:20];
    wire [4:0] IDEXrs1 = IDEXIR[19:15];
    wire [4:0] IDEXrs2 = IDEXIR[24:20];
    wire [4:0] EXMEMrd = EXMEMIR[11:7];
    wire [4:0] MEMWBrd = MEMWBIR[11:7];

    wire [6:0] IDEXop  = IDEXIR[6:0];
    wire [6:0] EXMEMop = EXMEMIR[6:0];
    wire [6:0] MEMWBop = MEMWBIR[6:0];

    wire [1:0] forwardA, forwardB;
    wire [31:0] Ain, Bin;
    wire stall, branch_taken;
    wire [31:0] branch_target;

    ForwardingUnit fw_unit (
        .idex_rs1(IDEXrs1), .idex_rs2(IDEXrs2),
        .exmem_rd(EXMEMrd), .memwb_rd(MEMWBrd),
        .exmem_op(EXMEMop), .memwb_op(MEMWBop),
        .forwardA(forwardA), .forwardB(forwardB)
    );

    HazardDetectionUnit hz_unit (
        .idex_rs1(IDEXrs1), .idex_rs2(IDEXrs2),
        .exmem_rd(EXMEMrd), .idex_op(IDEXop),
        .exmem_op(EXMEMop), .stall(stall)
    );

    assign Ain = (forwardA == FROM_MEM)    ? EXMEMALUOut :
                 (forwardA == FROM_WB_ALU) ? MEMWBValue  :
                 (forwardA == FROM_WB_LD)  ? MEMWBValue  : IDEXA;

    assign Bin = (forwardB == FROM_MEM)    ? EXMEMALUOut :
                 (forwardB == FROM_WB_ALU) ? MEMWBValue  :
                 (forwardB == FROM_WB_LD)  ? MEMWBValue  : IDEXB;

    BranchUnit br_unit (
        .pc_ex(IDEXPC), .rs1_value(Ain), .rs2_value(Bin),
        .instruction(IDEXIR), .branch_taken(branch_taken),
        .branch_target(branch_target)
    );

    integer i;
    wire [31:0] imm_i = {{20{IDEXIR[31]}}, IDEXIR[31:20]};
    wire [31:0] imm_s = {{20{IDEXIR[31]}}, IDEXIR[31:25], IDEXIR[11:7]};

    always @(posedge clock) begin
        if (reset) begin
            PC <= 0; IFIDIR <= NOP; IDEXIR <= NOP; EXMEMIR <= NOP; MEMWBIR <= NOP;
            halt <= 0; for (i=0; i<32; i=i+1) Regs[i] <= 0;
        end else if (!halt) begin
            if (MEMWBop == HALT_OP) halt <= 1;
            else begin
                if (~stall) begin
                    if (branch_taken) begin
                        PC <= branch_target; IFIDIR <= NOP; IDEXIR <= NOP;
                        EXMEMIR <= IDEXIR; EXMEMB <= Bin; EXMEMALUOut <= 0;
                    end else begin
                        IFIDIR <= IMemory[PC >> 2]; IFIDPC <= PC; PC <= PC + 4;
                        IDEXA <= Regs[IFIDrs1]; IDEXB <= Regs[IFIDrs2];
                        IDEXIR <= IFIDIR; IDEXPC <= IFIDPC;
                        if (IDEXop == LW || IDEXop == ALUop) EXMEMALUOut <= Ain + imm_i;
                        else if (IDEXop == SW) EXMEMALUOut <= Ain + imm_s;
                        EXMEMIR <= IDEXIR; EXMEMB <= Bin;
                    end
                end else begin
                    EXMEMIR <= NOP; EXMEMALUOut <= 0;
                end
                if (EXMEMop == ALUop) MEMWBValue <= EXMEMALUOut;
                else if (EXMEMop == LW) MEMWBValue <= DMemory[EXMEMALUOut >> 2];
                else if (EXMEMop == SW) DMemory[EXMEMALUOut >> 2] <= EXMEMB;
                MEMWBIR <= EXMEMIR;
                if (((MEMWBop == LW) || (MEMWBop == ALUop)) && (MEMWBrd != 0)) Regs[MEMWBrd] <= MEMWBValue;
                Regs[0] <= 0;
            end
        end
    end
endmodule