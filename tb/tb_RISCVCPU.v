`timescale 1ns/1ps

module tb_RISCVCPU;
    reg clock, reset;
    wire halt;
    integer i;

    RISCVCPU cpu (.clock(clock), .reset(reset), .halt(halt));

    initial begin
        clock = 0;
        forever #5 clock = ~clock;
    end

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, tb_RISCVCPU);
        
        for (i=0; i<1024; i=i+1) begin
            cpu.IMemory[i] = 32'h0000_0013; // nop
            cpu.DMemory[i] = 0;
        end
        
        // Programa de teste: RAW Hazards sem NOPs manuais
        cpu.DMemory[0] = 10;
        cpu.IMemory[0] = 32'h00002083; // lw x1, 0(x0)  -> x1=10
        cpu.IMemory[1] = 32'h00508113; // addi x2, x1, 5 -> x2=15 (Hazard Load-Use!)
        cpu.IMemory[2] = 32'h00110193; // addi x3, x2, 1 -> x3=16 (Hazard EX-EX)
        cpu.IMemory[3] = 32'h00302223; // sw x3, 4(x0)   -> mem[1]=16
        cpu.IMemory[4] = 32'h0000000b; // halt

        reset = 1; #20; reset = 0;
        while(!halt) @(posedge clock);
        
        $display("--- RESULTADOS PARTE 3 ---");
        $display("x1: %d, x2: %d, x3: %d", cpu.Regs[1], cpu.Regs[2], cpu.Regs[3]);
        if (cpu.Regs[3] == 16) $display("TESTE PASSOU!");
        else $display("TESTE FALHOU!");
        $finish;
    end
endmodule