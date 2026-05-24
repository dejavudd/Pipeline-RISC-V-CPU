module BRANCH_PRE(
    input   wire        clk,
    input   wire        rst,
    input   wire[31:0]  pc_i,
    input   wire[31:0]  inst_i,
    input   wire        Branch,
    input   wire        Accept,
    input   wire        Predict,
    input   wire        idSel,
    input   wire[31:0]  idPC,                                           
    output  reg         PreBranch,
    output  reg [31:0]  PreAddr,
    output  reg         PreAccept,
    output  reg         PreSel
);

    reg [9:0]   AllAddrRec[0:4095];
    reg [1:0]   AllPre[0:1023];
    
    reg [11:0]  GlobalRec;          // 全局历史记录寄存器
    reg [1:0]   GlobalPre[0:4095];  // 全局预测表
    
    reg [9:0]   LocalAddrRec[0:1023];
    reg [1:0]   LocalPre[0:1023];
    
    integer i;

    // ==========================================
    // 1. 初始化逻辑 (用于仿真和 FPGA 上电初值)
    //    替代了原来的复位死循环
    // ==========================================
    initial begin
        GlobalRec = 12'b0;
        // 初始化数组，防止仿真时出现 X 态
        for (i = 0; i < 4096; i = i + 1) begin
            AllAddrRec[i] = 10'b0;
            GlobalPre[i]  = 2'b0; // 弱跳转不选中 (00)
        end
        for (i = 0; i < 1024; i = i + 1) begin
            AllPre[i]       = 2'b0;
            LocalAddrRec[i] = 10'b0;
            LocalPre[i]     = 2'b0;
        end
    end

    // ==========================================
    // 2. 状态更新逻辑 (时序逻辑)
    // ==========================================
    // GlobalRec 是单个寄存器，可以保留复位逻辑
    always @ (posedge clk or posedge rst) begin
        if (rst)
            GlobalRec <= 12'b0;
        else
            GlobalRec <= (GlobalRec << 1 | Accept);
    end

    always @ (posedge clk) begin
        if (Branch && Predict && idSel && (GlobalPre[GlobalRec] < 3))
            GlobalPre[GlobalRec] <= GlobalPre[GlobalRec] + 1;
        else if (Branch && !Predict && idSel && (GlobalPre[GlobalRec] > 0))
            GlobalPre[GlobalRec] <= GlobalPre[GlobalRec] - 1;
    end


    always @ (posedge clk) begin
        if (Branch && Predict && !idSel && (LocalPre[LocalAddrRec[idPC[11:2]]] < 3))
            LocalPre[LocalAddrRec[idPC[11:2]]] <= LocalPre[LocalAddrRec[idPC[11:2]]] + 1;
        else if (Branch && !Predict && !idSel && (LocalPre[LocalAddrRec[idPC[11:2]]] > 0))
            LocalPre[LocalAddrRec[idPC[11:2]]] <= LocalPre[LocalAddrRec[idPC[11:2]]] - 1;
    end

    // ==========================================
    // 3. 预测逻辑 (组合逻辑) - 保持原样
    // ==========================================

    // 计算 PreBranch
    always @ (*) begin
        if (rst)
            PreBranch = 1'b0;
        else if (inst_i[6:0] == 7'b1100011)
            PreBranch = 1'b1;
        else
            PreBranch = 1'b0;
    end

    // 计算预测地址 PreAddr
    always @ (*) begin
        if (rst) begin
            PreAddr = 32'b0;
        end
        else if (inst_i[6:0] == 7'b1100011) begin
            // 读取 RAM/数组
            if ( AllPre[AllAddrRec[pc_i[13:2]]][1] ) begin
                if ( GlobalPre[GlobalRec][1] )
                    PreAddr = pc_i + {{20{inst_i[31]}}, inst_i[7], inst_i[30:25], inst_i[11:8], 1'b0};
                else
                    PreAddr = pc_i + 4;
            end
            else begin
                if ( LocalPre[LocalAddrRec[pc_i[11:2]]][1] )
                    PreAddr = pc_i + {{20{inst_i[31]}}, inst_i[7], inst_i[30:25], inst_i[11:8], 1'b0};
                else
                    PreAddr = pc_i + 4;
            end
        end
        else begin
            PreAddr = pc_i + 4;
        end
    end

    // 计算 PreAccept
    always @ (*) begin
        if (rst) begin
            PreAccept = 1'b0;
        end
        else if (inst_i[6:0] == 7'b1100011) begin
            if ( AllPre[AllAddrRec[pc_i[13:2]]][1] ) begin
                if (GlobalPre[GlobalRec][1])
                    PreAccept = 1'b1;
                else
                    PreAccept = 1'b0;
            end
            else begin
                if ( LocalPre[LocalAddrRec[pc_i[11:2]]][1] )
                    PreAccept = 1'b1;
                else
                    PreAccept = 1'b0;
            end
        end
        else begin
             PreAccept = 1'b0;
        end
    end

    // 计算 PreSel
    always @ (*) begin
        if (rst) 
            PreSel = 1'b0;
        else if (inst_i[6:0] == 7'b1100011) begin
            if (AllPre[AllAddrRec[pc_i[13:2]]][1])
                PreSel = 1'b1;
            else
                PreSel = 1'b0;
        end
        else
            PreSel = 1'b0;
    end

endmodule