module ID_EX(

	input   wire        clk,
	input   wire        rst,
	input   wire[5:0]   stall,
	input   wire[4:0]   idALUop,
	input   wire[31:0]  idReg1,
	input   wire[31:0]  idReg2,
	input   wire[4:0]   idRegAddr1, // Added for Forwarding
	input   wire[4:0]   idRegAddr2, // Added for Forwarding
	input   wire[4:0]   idWriteNum,
	input   wire        idWriteReg,	
	input   wire[31:0]  idLinkAddr,
	input   wire[31:0]  idInst,	
	output  reg [4:0]   exALUop,
	output  reg [31:0]  exLinkAddr,
	output  reg [31:0]  exInst,
	output  reg [31:0]  exReg1,
	output  reg [31:0]  exReg2,
	output  reg [4:0]   exRegAddr1, // Added for Forwarding
	output  reg [4:0]   exRegAddr2, // Added for Forwarding
	output  reg [4:0]   exWriteNum,
	output  reg         exWriteReg
	
);

/*
 * This always part controls the signal exALUop.
 */
always @ (posedge clk) begin
    if (rst)
        exALUop <= 5'b0;
    else if (stall[3:2] == 2'b01)
        exALUop <= 5'b0;
    else if (!stall[2]) begin
        exALUop <= idALUop;
    end
end

/*
 * This always part controls the signal exReg1.
 */
always @ (posedge clk) begin
    if (rst)
        exReg1 <= 32'b0;
    else if (stall[3:2] == 2'b01)
        exReg1 <= 32'b0;
    else if (!stall[2])
        exReg1 <= idReg1;
end

/*
 * This always part controls the signal exReg2.
 */
always @ (posedge clk) begin
    if (rst)
        exReg2 <= 32'b0;
    else if (stall[3:2] == 2'b01)
        exReg2 <= 32'b0;
    else if (!stall[2])
        exReg2 <= idReg2;
end

/*
 * This always part controls the signal exRegAddr1.
 */
always @ (posedge clk) begin
    if (rst)
        exRegAddr1 <= 5'b0;
    else if (stall[3:2] == 2'b01)
        exRegAddr1 <= 5'b0;
    else if (!stall[2])
        exRegAddr1 <= idRegAddr1;
end

/*
 * This always part controls the signal exRegAddr2.
 */
always @ (posedge clk) begin
    if (rst)
        exRegAddr2 <= 5'b0;
    else if (stall[3:2] == 2'b01)
        exRegAddr2 <= 5'b0;
    else if (!stall[2])
        exRegAddr2 <= idRegAddr2;
end

/*
 * This always part controls the signal exWriteNum.
 */
always @ (posedge clk) begin
    if (rst)
        exWriteNum <= 5'b0;
    else if (stall[3:2] == 2'b01)
        exWriteNum <= 5'b0;
    else if (!stall[2])
        exWriteNum <= idWriteNum;
end

/*
 * This always part controls the signal exWriteReg.
 */
always @ (posedge clk) begin
    if (rst)
        exWriteReg <= 1'b0;
    else if (stall[3:2] == 2'b01)
        exWriteReg <= 1'b0;
    else if (!stall[2])
        exWriteReg <= idWriteReg;
end

/*
 * This always part controls the signal exLinkAddr.
 */
always @ (posedge clk) begin
    if (rst)
        exLinkAddr <= 32'b0;
    else if (stall[3:2] == 2'b01)
        exLinkAddr <= 32'b0;
    else if (!stall[2])
        exLinkAddr <= idLinkAddr;
end

/*
 * This always part controls the signal exInst.
 */
always @ (posedge clk) begin
    if (rst)
        exInst <= 32'b0;
    else if (stall[3:2] == 2'b01)
        exInst <= 32'b0;
    else if (!stall[2])
        exInst <= idInst;
end

endmodule