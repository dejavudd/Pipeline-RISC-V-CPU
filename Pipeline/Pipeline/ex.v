module EX(

	input	wire	    rst,
	input	wire[4:0]   ALUop_i,
    input   wire[31:0]  Oprend1,
    input   wire[31:0]  Oprend2,
    input   wire[4:0]   WriteDataNum_i,
	input 	wire		WriteReg_i,
	input	wire[31:0]  LinkAddr,
	input   wire[31:0]  inst_i,
    
    // Forwarding inputs
    input   wire[4:0]   RegAddr1_i,
    input   wire[4:0]   RegAddr2_i,
    input   wire        mem_WriteReg_i,
    input   wire[4:0]   mem_WriteDataNum_i,
    input   wire[31:0]  mem_WriteData_i,
    input   wire        wb_WriteReg_i,
    input   wire[4:0]   wb_WriteDataNum_i,
    input   wire[31:0]  wb_WriteData_i,

	output	reg 		WriteReg_o,
	output	wire[4:0]	ALUop_o,
	output	reg [4:0]	WriteDataNum_o,
	output	reg [31:0]	WriteData_o,
    output  wire[31:0]  MemAddr_o,
    output  wire[31:0]  Result
    
    );
 
    assign ALUop_o   = ALUop_i;
    
    // Forwarding Logic
    reg [31:0] real_op1;
    reg [31:0] real_op2;
    
    always @ (*) begin
        if (mem_WriteReg_i && (mem_WriteDataNum_i == RegAddr1_i) && (mem_WriteDataNum_i != 0))
            real_op1 = mem_WriteData_i;
        else if (wb_WriteReg_i && (wb_WriteDataNum_i == RegAddr1_i) && (wb_WriteDataNum_i != 0))
            real_op1 = wb_WriteData_i;
        else
            real_op1 = Oprend1;
    end

    always @ (*) begin
        if (mem_WriteReg_i && (mem_WriteDataNum_i == RegAddr2_i) && (mem_WriteDataNum_i != 0))
            real_op2 = mem_WriteData_i;
        else if (wb_WriteReg_i && (wb_WriteDataNum_i == RegAddr2_i) && (wb_WriteDataNum_i != 0))
            real_op2 = wb_WriteData_i;
        else
            real_op2 = Oprend2;
    end

    assign Result    = real_op2; // For SW, store data is rs2 (after forwarding)
    
	assign MemAddr_o = real_op1 + ((inst_i[6:0] == 7'b0000011) ? {{20{inst_i[31:31]}}, inst_i[31:20]} : {{20{inst_i[31:31]}}, inst_i[31:25], inst_i[11:7]});

/*
 * This always part controls the WriteDatamNum_o.
 */    
always @ (*) begin
    WriteDataNum_o <= WriteDataNum_i;
end

/*
 * This always part controls the WriteReg_i.
 */    
always @ (*) begin
    WriteReg_o <= WriteReg_i;
end

/*
 * This always part controls the WriteData_o.
 */    
always @ (*) begin
	if (rst)
		WriteData_o <= 32'b0;
	else begin
		case (ALUop_i)
            // Branch/Jump
		    5'b10000: WriteData_o <= LinkAddr; 					// jal
        	5'b10001: WriteData_o <= LinkAddr; 					// beq
        	5'b10010: WriteData_o <= LinkAddr; 					// blt
            
            // Memory
        	5'b10100: WriteData_o <= 32'b0; 					// lw
            5'b10101: WriteData_o <= 32'b0; 					// sw
            
            // Arithmetic
            5'b01100: WriteData_o <= real_op1 +  real_op2;  		// addi
            5'b01101: WriteData_o <= real_op1 +  real_op2;  		// add
            5'b01110: WriteData_o <= real_op1 -  real_op2;  		// sub
            
            // Logic
            5'b01000: WriteData_o <= real_op1 << real_op2[4:0];	// sll
            5'b00110: WriteData_o <= real_op1 ^  real_op2; 		// xor
            5'b01001: WriteData_o <= real_op1 >> real_op2[4:0];  	// srl
            5'b00101: WriteData_o <= real_op1 |  real_op2;  		// or
            5'b00100: WriteData_o <= real_op1 &  real_op2;  		// and
            
            // Added Instructions
            5'b01111: WriteData_o <= ($signed(real_op1) < $signed(real_op2)) ? 32'd1 : 32'd0; // slt
            5'b11000: WriteData_o <= (real_op1 < real_op2) ? 32'd1 : 32'd0; // sltu
            5'b11001: WriteData_o <= ($signed(real_op1) >>> real_op2[4:0]); // sra
            5'b00010: WriteData_o <= real_op2; // lui (imm is passed in Reg2)
            5'b00011: WriteData_o <= real_op1 + real_op2; // auipc (Reg1 is PC, Reg2 is imm)
            
            // RV32M - Multiplication
            5'b11010: WriteData_o <= $signed(real_op1) * $signed(real_op2); // mul (lower 32)
            5'b11011: WriteData_o <= ($signed({ {32{real_op1[31]}}, real_op1 }) * $signed({ {32{real_op2[31]}}, real_op2 })) >> 32; // mulh (upper 32 signed)

            // RV32M - Division
            5'b11100: begin // div
                if (real_op2 == 0) WriteData_o <= -1; 
                else if (real_op1 == 32'h80000000 && real_op2 == -1) WriteData_o <= 32'h80000000; 
                else WriteData_o <= $signed(real_op1) / $signed(real_op2);
            end
            5'b11101: begin // divu
                if (real_op2 == 0) WriteData_o <= -1;
                else WriteData_o <= real_op1 / real_op2;
            end
            5'b11110: begin // rem
                if (real_op2 == 0) WriteData_o <= real_op1;
                else if (real_op1 == 32'h80000000 && real_op2 == -1) WriteData_o <= 0;
                else WriteData_o <= $signed(real_op1) % $signed(real_op2);
            end
            5'b11111: begin // remu
                if (real_op2 == 0) WriteData_o <= real_op1;
                else WriteData_o <= real_op1 % real_op2;
            end

			default:  WriteData_o <= 32'b0;
		endcase
	end
end

endmodule