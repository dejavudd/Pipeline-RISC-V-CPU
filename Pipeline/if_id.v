module PC_ID(
    input      wire        clk,
    input      wire        rst,
    input      wire[5:0]   stall,
    
    // 【新增】必须加上 flush 端口，否则 riscv.v 会报错
    input      wire        flush,
    
    input      wire[31:0]  ifPC,
    input      wire[31:0]  ifInst,
    input      wire        Predict_i,
    output     reg         Predict_o,
    output     reg[31:0]   idPC,
    output     reg[31:0]   idInst
);

    always @ (posedge clk) begin
        if (rst) begin
            idPC <= 32'b0; 
            idInst <= 32'b0;
            Predict_o <= 1'b0;
        end
        else if (flush) begin
            idPC <= 32'b0;       // 或者保持原值，关键是指令要清零
            idInst <= 32'b0;     // 变成 NOP
            Predict_o <= 1'b0;
        end
        else if (stall[1] == 1'b1) begin
            // 暂停：保持原值
            idPC <= idPC; 
            idInst <= idInst;
            Predict_o <= Predict_o;
        end
        else if (stall[1] == 1'b0) begin
            // 正常流动
            idPC <= ifPC;
            idInst <= ifInst;
            Predict_o <= Predict_i;
        end
    end
    
endmodule