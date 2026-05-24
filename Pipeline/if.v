module PC(
    input   wire        clk,
    input   wire        rst,
    input   wire        Branch,     // 传统分支信号
    input   wire[31:0]  Addr,       // 传统分支地址
    input   wire[5:0]   stall,
    input   wire        PreBranch,  // 分支预测
    input   wire[31:0]  PreAddr,
    
    // Recovery inputs
    input   wire        Flush,
    input   wire[31:0]  CorrectPC,
    
    output  reg         ce,
    output  reg [31:0]  PC
);

    always @ (posedge clk) begin
        if (rst)
            ce <= 1'b0;
        else
            ce <= 1'b1;
    end

    always @ (posedge clk) begin
        if (!ce) begin
            PC <= 32'b0;
        end
        else if (!stall[0]) begin
            if (Flush) begin
                // 最高优先级：JAL 跳转或预测错误恢复
                PC <= CorrectPC;
            end
            else if (PreBranch) begin
                // 分支预测
                PC <= PreAddr;
            end
            else begin
                // 正常执行
                PC <= PC + 4'h4;
            end
        end
    end

endmodule