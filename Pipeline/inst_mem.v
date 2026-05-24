module inst_mem(
    input   wire        ce,    // chip select signal
    input   wire[31:0]  addr,  // instruction address
    output  reg [31:0]  inst   // instruction
);

    // 定义指令内存：深度 1024 个字 (4KB)
    reg[31:0]  inst_memory[0:1023];

    integer i;

    initial begin
        // 初始化：先全部清零
        for (i = 0; i < 1024; i = i + 1) begin
            inst_memory[i] = 32'b0;
        end

        // 从文件读取机器码

        $readmemh("E:/RISC-V/Pipeline/test_all.txt", inst_memory);
    end

    // 读指令逻辑
    always @ (*) begin
        if (!ce) 
            inst <= 32'b0;
        else
            // addr 是字节地址，inst_memory 是字地址，所以要右移 2 位
            inst <= inst_memory[addr[31:2]];
    end

endmodule