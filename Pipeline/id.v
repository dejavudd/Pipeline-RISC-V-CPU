module ID(

    input       wire        rst,
    input       wire[31:0]  pc_i,
    input       wire[31:0]  inst_i,
    input       wire[31:0]  RegData1,
    input       wire[31:0]  RegData2,

    input       wire[4:0]   exALUop,
    input       wire        exWriteReg,
    input       wire[31:0]  exWriteData,
    input       wire[4:0]   exWriteNum,
    input       wire        memWriteReg,
    input       wire[31:0]  memWriteData,
    input       wire[4:0]   memWriteNum,
    input       wire        Predict,
    
    output  reg             RegRead1,
    output  reg             RegRead2,
    output  reg [4:0]       RegAddr1,
    output  reg [4:0]       RegAddr2,

    output  reg [4:0]       ALUop,
    output  reg [31:0]      Reg1,
    output  reg [31:0]      Reg2,
    output  reg [4:0]       WriteData,
    output  reg             WriteReg,

    output  reg             Branch,
    output  reg [31:0]      BranchAddr,
    output  reg [31:0]      LinkAddr,
    output  wire[31:0]      inst_o,
    output  wire[31:0]      pc_o,
    output  reg             BranchFlag,
    output  reg             Accept,
    output  reg             PredictFlag,
    output  reg             StallBranch,    
    output  wire            StallReqLoad,
    
    // Branch Recovery
    output  reg             Flush,
    output  reg [31:0]      CorrectPC

);

    reg inst_valid;
    reg [31:0] imm;

    wire[31:0] pc_add_4;
    wire[31:0] pc_add_imm_B;
    wire[31:0] pc_add_imm_J;
    wire[4:0]  rs1_addr = inst_i[19:15];
    wire[4:0]  rs2_addr = inst_i[24:20];
    wire[4:0]  rd_addr  = inst_i[11:7];


    wire[31:0] imm_I = {{21{inst_i[31:31]}}, inst_i[30:20]};
    wire[31:0] imm_S = {{21{inst_i[31:31]}}, inst_i[30:25], inst_i[11:7]};
    wire[31:0] imm_B = {{20{inst_i[31:31]}}, inst_i[ 7: 7], inst_i[30:25], inst_i[11:8], 1'b0};
    wire[31:0] imm_J = {{12{inst_i[31:31]}}, inst_i[19:12], inst_i[20:20], inst_i[30:25], inst_i[24:21], 1'b0};
    wire[31:0] imm_U = {inst_i[31:12], 12'b0}; 

    assign inst_o = inst_i;
    assign pc_o = pc_i;
    assign pc_add_4 = pc_i + 4;
    assign pc_add_imm_B = pc_i + imm_B;
    assign pc_add_imm_J = pc_i + imm_J;


    reg StallReq1;
    reg StallReq2;
    wire PreInstLoad;

    assign StallReqLoad = StallReq1 | StallReq2;
    assign PreInstLoad  = ( (exALUop == 5'b10100) ) ? 1'b1 : 1'b0;

    // ALUop logic
    always @ (*) begin
        if (rst) ALUop <= 5'b0;
        else begin
            casex (inst_i)
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx1101111: ALUop <= 5'b10000;  // jal
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx1100111: ALUop <= 5'b10000;  // jalr
                32'bxxxxxxxxxxxxxxxxx000xxxxx1100011: ALUop <= 5'b10001;  // beq
                32'bxxxxxxxxxxxxxxxxx001xxxxx1100011: ALUop <= 5'b10001;  // bne
                32'bxxxxxxxxxxxxxxxxx100xxxxx1100011: ALUop <= 5'b10010;  // blt
                32'bxxxxxxxxxxxxxxxxx101xxxxx1100011: ALUop <= 5'b10010;  // bge
                32'bxxxxxxxxxxxxxxxxx110xxxxx1100011: ALUop <= 5'b10010;  // bltu
                32'bxxxxxxxxxxxxxxxxx111xxxxx1100011: ALUop <= 5'b10010;  // bgeu
                32'bxxxxxxxxxxxxxxxxx010xxxxx0000011: ALUop <= 5'b10100;  // lw
                32'bxxxxxxxxxxxxxxxxx010xxxxx0100011: ALUop <= 5'b10101;  // sw
                32'bxxxxxxxxxxxxxxxxx000xxxxx0010011: ALUop <= 5'b01100;  // addi
                32'bxxxxxxxxxxxxxxxxx010xxxxx0010011: ALUop <= 5'b01111;  // slti
                32'bxxxxxxxxxxxxxxxxx011xxxxx0010011: ALUop <= 5'b11000;  // sltiu
                32'bxxxxxxxxxxxxxxxxx100xxxxx0010011: ALUop <= 5'b00110;  // xori
                32'bxxxxxxxxxxxxxxxxx110xxxxx0010011: ALUop <= 5'b00101;  // ori
                32'bxxxxxxxxxxxxxxxxx111xxxxx0010011: ALUop <= 5'b00100;  // andi
                32'b0000000xxxxxxxxxx001xxxxx0010011: ALUop <= 5'b01000;  // slli
                32'b0000000xxxxxxxxxx101xxxxx0010011: ALUop <= 5'b01001;  // srli
                32'b0100000xxxxxxxxxx101xxxxx0010011: ALUop <= 5'b11001;  // srai
                32'b0000000xxxxxxxxxx000xxxxx0110011: ALUop <= 5'b01101;  // add
                32'b0100000xxxxxxxxxx000xxxxx0110011: ALUop <= 5'b01110;  // sub
                32'b0000000xxxxxxxxxx001xxxxx0110011: ALUop <= 5'b01000;  // sll
                32'b0000000xxxxxxxxxx010xxxxx0110011: ALUop <= 5'b01111;  // slt
                32'b0000000xxxxxxxxxx011xxxxx0110011: ALUop <= 5'b11000;  // sltu
                32'b0000000xxxxxxxxxx100xxxxx0110011: ALUop <= 5'b00110;  // xor
                32'b0000000xxxxxxxxxx101xxxxx0110011: ALUop <= 5'b01001;  // srl
                32'b0100000xxxxxxxxxx101xxxxx0110011: ALUop <= 5'b11001;  // sra
                32'b0000000xxxxxxxxxx110xxxxx0110011: ALUop <= 5'b00101;  // or
                32'b0000000xxxxxxxxxx111xxxxx0110011: ALUop <= 5'b00100;  // and
                32'b0000001xxxxxxxxxx000xxxxx0110011: ALUop <= 5'b11010;  // mul (RV32M 标准)
                32'b0000010xxxxxxxxxx000xxxxx0110011: ALUop <= 5'b11010;  // mul (兼容某些编译器生成的 022 编码)
                32'b0000001xxxxxxxxxx001xxxxx0110011: ALUop <= 5'b11011;  // mulh
                32'b0000001xxxxxxxxxx100xxxxx0110011: ALUop <= 5'b11100;  // div
                32'b0000001xxxxxxxxxx101xxxxx0110011: ALUop <= 5'b11101;  // divu
                32'b0000001xxxxxxxxxx110xxxxx0110011: ALUop <= 5'b11110;  // rem
                32'b0000001xxxxxxxxxx111xxxxx0110011: ALUop <= 5'b11111;  // remu
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx0110111: ALUop <= 5'b00010;  // lui
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx0010111: ALUop <= 5'b00011;  // auipc
                default: ALUop <= 5'b0;
            endcase
        end
    end

    // WriteReg logic
    always @ (*) begin
        if (rst) WriteReg <= 1'b0;
        else begin
            casex (inst_i)
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx1101111: WriteReg <= 1'b1;  // jal
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx1100111: WriteReg <= 1'b1;  // jalr
                32'bxxxxxxxxxxxxxxxxx000xxxxx1100011: WriteReg <= 1'b0;
                32'bxxxxxxxxxxxxxxxxx001xxxxx1100011: WriteReg <= 1'b0;
                32'bxxxxxxxxxxxxxxxxx100xxxxx1100011: WriteReg <= 1'b0;
                32'bxxxxxxxxxxxxxxxxx101xxxxx1100011: WriteReg <= 1'b0;
                32'bxxxxxxxxxxxxxxxxx110xxxxx1100011: WriteReg <= 1'b0;
                32'bxxxxxxxxxxxxxxxxx111xxxxx1100011: WriteReg <= 1'b0;
                32'bxxxxxxxxxxxxxxxxx010xxxxx0000011: WriteReg <= 1'b1;  // lw
                32'bxxxxxxxxxxxxxxxxx010xxxxx0100011: WriteReg <= 1'b0;  // sw
                32'bxxxxxxxxxxxxxxxxx000xxxxx0010011: WriteReg <= 1'b1;  // addi
                32'bxxxxxxxxxxxxxxxxx010xxxxx0010011: WriteReg <= 1'b1;
                32'bxxxxxxxxxxxxxxxxx011xxxxx0010011: WriteReg <= 1'b1;
                32'bxxxxxxxxxxxxxxxxx100xxxxx0010011: WriteReg <= 1'b1;
                32'bxxxxxxxxxxxxxxxxx110xxxxx0010011: WriteReg <= 1'b1;
                32'bxxxxxxxxxxxxxxxxx111xxxxx0010011: WriteReg <= 1'b1;
                32'b0000000xxxxxxxxxx001xxxxx0010011: WriteReg <= 1'b1;
                32'b0000000xxxxxxxxxx101xxxxx0010011: WriteReg <= 1'b1;
                32'b0100000xxxxxxxxxx101xxxxx0010011: WriteReg <= 1'b1;
                32'b0000000xxxxxxxxxx000xxxxx0110011: WriteReg <= 1'b1;
                32'b0100000xxxxxxxxxx000xxxxx0110011: WriteReg <= 1'b1;
                32'b0000000xxxxxxxxxx001xxxxx0110011: WriteReg <= 1'b1;
                32'b0000000xxxxxxxxxx010xxxxx0110011: WriteReg <= 1'b1;
                32'b0000000xxxxxxxxxx011xxxxx0110011: WriteReg <= 1'b1;
                32'b0000000xxxxxxxxxx100xxxxx0110011: WriteReg <= 1'b1;
                32'b0000000xxxxxxxxxx101xxxxx0110011: WriteReg <= 1'b1;
                32'b0100000xxxxxxxxxx101xxxxx0110011: WriteReg <= 1'b1;
                32'b0000000xxxxxxxxxx110xxxxx0110011: WriteReg <= 1'b1;
                32'b0000000xxxxxxxxxx111xxxxx0110011: WriteReg <= 1'b1;
                32'b0000001xxxxxxxxxx000xxxxx0110011: WriteReg <= 1'b1;
                32'b0000001xxxxxxxxxx001xxxxx0110011: WriteReg <= 1'b1;
                32'b0000001xxxxxxxxxx100xxxxx0110011: WriteReg <= 1'b1;
                32'b0000001xxxxxxxxxx101xxxxx0110011: WriteReg <= 1'b1;
                32'b0000001xxxxxxxxxx110xxxxx0110011: WriteReg <= 1'b1;
                32'b0000001xxxxxxxxxx111xxxxx0110011: WriteReg <= 1'b1;
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx0110111: WriteReg <= 1'b1;
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx0010111: WriteReg <= 1'b1;
                default: WriteReg <= 1'b0;
            endcase
        end
    end

    // inst_valid
    always @ (*) begin
        if (rst) inst_valid <= 1'b0;
        else inst_valid <= 1'b0; 
    end

    // RegRead1
    always @ (*) begin
        if (rst) RegRead1 <= 1'b0;
        else begin
            casex (inst_i)
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx1101111: RegRead1 <= 1'b0;
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx1100111: RegRead1 <= 1'b1;
                32'bxxxxxxxxxxxxxxxxx000xxxxx1100011: RegRead1 <= 1'b1;
                32'bxxxxxxxxxxxxxxxxx001xxxxx1100011: RegRead1 <= 1'b1;
                32'bxxxxxxxxxxxxxxxxx100xxxxx1100011: RegRead1 <= 1'b1;
                32'bxxxxxxxxxxxxxxxxx101xxxxx1100011: RegRead1 <= 1'b1;
                32'bxxxxxxxxxxxxxxxxx110xxxxx1100011: RegRead1 <= 1'b1;
                32'bxxxxxxxxxxxxxxxxx111xxxxx1100011: RegRead1 <= 1'b1;
                32'bxxxxxxxxxxxxxxxxx010xxxxx0000011: RegRead1 <= 1'b1;
                32'bxxxxxxxxxxxxxxxxx010xxxxx0100011: RegRead1 <= 1'b1;
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx0010011: RegRead1 <= 1'b1;
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx0110011: RegRead1 <= 1'b1;
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx0110111: RegRead1 <= 1'b0;
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx0010111: RegRead1 <= 1'b0;
                default: RegRead1 <= 1'b0;
            endcase
        end
    end

    // RegRead2
    always @ (*) begin
        if (rst) RegRead2 <= 1'b0;
        else begin
            casex (inst_i)
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx1101111: RegRead2 <= 1'b0;
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx1100111: RegRead2 <= 1'b0;
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx1100011: RegRead2 <= 1'b1;
                32'bxxxxxxxxxxxxxxxxx010xxxxx0000011: RegRead2 <= 1'b0;
                32'bxxxxxxxxxxxxxxxxx010xxxxx0100011: RegRead2 <= 1'b1;
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx0010011: RegRead2 <= 1'b0;
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx0110011: RegRead2 <= 1'b1;
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx0110111: RegRead2 <= 1'b0;
                32'bxxxxxxxxxxxxxxxxxxxxxxxxx0010111: RegRead2 <= 1'b0;
                default: RegRead2 <= 1'b0;
            endcase
        end
    end

    // Imm
    always @ (*) begin
        if (rst) imm <= 32'b0;
        else if (inst_i[6:0] == 7'b0010011) imm <= imm_I;
        else if (inst_i[6:0] == 7'b0000011) imm <= imm_I;
        else if (inst_i[6:0] == 7'b1100111) imm <= imm_I;
        else if (inst_i[6:0] == 7'b0100011) imm <= imm_S;
        else if (inst_i[6:0] == 7'b0110111 || inst_i[6:0] == 7'b0010111) imm <= imm_U;
        else imm <= 32'b0;
    end

    // LinkAddr
    always @ (*) begin
        if (rst) LinkAddr <= 32'b0;
        else if (inst_i[6:0] == 7'b1101111 || inst_i[6:0] == 7'b1100111) LinkAddr <= pc_add_4;
        else LinkAddr <= 32'b0;
    end

    // BranchAddr
    always @ (*) begin
        if (rst) BranchAddr <= 32'b0;
        else if (inst_i[6:0] == 7'b1101111) BranchAddr <= pc_add_imm_J;
        else if (inst_i[6:0] == 7'b1100111) BranchAddr <= (Reg1 + imm_I) & 32'hfffffffe;
        else if (inst_i[6:0] == 7'b1100011) BranchAddr <= pc_add_imm_B;
        else BranchAddr <= 32'b0;
    end

    // Branch
    always @ (*) begin
        if (rst) Branch <= 1'b0;
        else if (inst_i[6:0] == 7'b1101111 || inst_i[6:0] == 7'b1100111 || inst_i[6:0] == 7'b1100011) Branch <= 1'b1;
        else Branch <= 1'b0;
    end

    // WriteData
    always @ (*) begin
        if (rst) WriteData <= 5'b0;
        else WriteData <= rd_addr;
    end

    // RegAddr1
    always @ (*) begin
        if (rst) RegAddr1 <= 5'b0;
        else if (RegRead1) RegAddr1 <= rs1_addr;
        else RegAddr1 <= 5'b0;
    end

    // RegAddr2
    always @ (*) begin
        if (rst) RegAddr2 <= 5'b0;
        else if (RegRead2) RegAddr2 <= rs2_addr;
        else RegAddr2 <= 5'b0;
    end

    // Reg1：回归简单读取
    always @ (*) begin
        if (rst) 
            Reg1 <= 32'b0;
        else if (inst_i[6:0] == 7'b0010111) 
            Reg1 <= pc_i;  // auipc 使用 PC
        else if (RegRead1) 
            Reg1 <= RegData1;
        else 
            Reg1 <= 32'b0;
    end

    // Reg2：回归简单读取
    always @ (*) begin
        if (rst) 
            Reg2 <= 32'b0;
        else if (RegRead2) 
            Reg2 <= RegData2;
        else if (!RegRead2) 
            Reg2 <= imm;
        else 
            Reg2 <= 32'b0;
    end

    // BranchFlag
    always @ (*) begin
        if (rst) BranchFlag <= 1'b0;
        else if (inst_i[6:0] == 7'b1101111) BranchFlag <= 1'b1;
        else if (inst_i[6:0] == 7'b1100111) BranchFlag <= 1'b1;
        else if (inst_i[6:0] == 7'b1100011) begin
            case (inst_i[14:12]) 
                3'b000: BranchFlag <= (Reg1 == Reg2);
                3'b001: BranchFlag <= (Reg1 != Reg2);
                3'b100: BranchFlag <= ($signed(Reg1) < $signed(Reg2));
                3'b101: BranchFlag <= ($signed(Reg1) >= $signed(Reg2));
                3'b110: BranchFlag <= (Reg1 < Reg2);
                3'b111: BranchFlag <= (Reg1 >= Reg2);
                default: BranchFlag <= 1'b0;
            endcase
        end
        else BranchFlag <= 1'b0;
    end

    // Accept
    always @ (*) begin
        if (rst) Accept <= 1'b0;
        else if (inst_i[6:0] == 7'b1100011) Accept <= 1'b1;
        else Accept <= 1'b0;
    end

    // PredictFlag
    always @ (*) begin
        if (rst) PredictFlag <= 1'b0;
        else if (inst_i[6:0] == 7'b1101111) PredictFlag <= 1'b1;
        else if (inst_i[6:0] == 7'b1100011) PredictFlag <= Predict ? 1'b1 : 1'b0;
        else PredictFlag <= 1'b0;
    end

    // StallBranch (关键修正点 1：移除 JAL/JALR 的暂停)
    always @ (*) begin
        if (rst)
            StallBranch <= 1'b0;
        else
            StallBranch <= 1'b0;
    end

    // StallReq Logic：检测所有数据冒险 (硬件安全保障)
    // 当 ID 阶段需要的寄存器正在被 EX 或 MEM 阶段写入时，必须暂停
    // 这样可以确保像 blt 这样的指令在 ID 阶段能通过寄存器堆的 Bypass 拿到最新值
    wire reg1_hazard = (RegRead1 && RegAddr1 != 5'b0) && 
                       ((exWriteReg && exWriteNum == RegAddr1) || 
                        (memWriteReg && memWriteNum == RegAddr1));
    wire reg2_hazard = (RegRead2 && RegAddr2 != 5'b0) && 
                       ((exWriteReg && exWriteNum == RegAddr2) || 
                        (memWriteReg && memWriteNum == RegAddr2));

    assign StallReqLoad = reg1_hazard | reg2_hazard;

    // Branch Recovery (关键修正点 2：添加 JAL 的 Flush 逻辑)
    always @ (*) begin
        if (rst) begin
            Flush = 1'b0;
            CorrectPC = 32'b0;
        end
        else if (inst_i[6:0] == 7'b1100011) begin // Branch instruction
            if (BranchFlag == 1'b1 && PredictFlag == 1'b0) begin
                Flush = 1'b1;
                CorrectPC = BranchAddr;
            end
            else if (BranchFlag == 1'b0 && PredictFlag == 1'b1) begin
                Flush = 1'b1;
                CorrectPC = pc_add_4;
            end
            else begin
                Flush = 1'b0;
                CorrectPC = 32'b0;
            end
        end
        else if (inst_i[6:0] == 7'b1100111) begin // Jalr
            Flush = 1'b1; 
            CorrectPC = BranchAddr;
        end
        // 【关键新增】处理 JAL 的 Flush
        else if (inst_i[6:0] == 7'b1101111) begin // Jal
            Flush = 1'b1;
            CorrectPC = BranchAddr; // JAL 总是跳转，所以强制 Flush 并指向目标地址
        end
        else begin
            Flush = 1'b0;
            CorrectPC = 32'b0;
        end
    end

endmodule