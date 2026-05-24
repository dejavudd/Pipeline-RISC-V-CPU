module data_mem(

	input	wire		clk,
	input	wire		ce,		// Chip select signal, when it's high, enable data_mem.
	input	wire		we,		// When it's high, write data_mem. Otherwise read data_mem.
	input	wire[31:0]	addr,
	input	wire[31:0]	data_i,	// Data waiting for writing into data_mem
	output	reg [31:0]	data_o,	// Data reading from data_mem
	output 	wire[31:0]	verify	// test example.
	
);

	reg[7:0]  data[0:32'h400];
    
    initial begin : init_mem
        integer i;
        for (i = 0; i < 1025; i = i + 1) begin
            data[i] = 8'b0;
        end
    end

	assign verify = {data[15], data[14], data[13], data[12]};

always @ (posedge clk) begin
	if (ce && we) begin
        if (addr == 32'h10000000) begin
            $display("Fibonacci Output: %d (0x%h)", data_i, data_i);
        end
        else if (addr < 32'h400) begin
            data[addr]     <= data_i[7:0];
            data[addr + 1] <= data_i[15:8];
            data[addr + 2] <= data_i[23:16];
            data[addr + 3] <= data_i[31:24];
        end
	end
end

always @ (*) begin
	if (!ce)
		data_o <= 32'b0;
	else if(we == 1'b0) begin
        if (addr < 32'h400) begin
            data_o <= { 
                        data[addr + 3],
                        data[addr + 2],
                        data[addr + 1],
                        data[addr]   };
        end
        else begin
            data_o <= 32'b0;
        end
	end else
		data_o <= 32'b0;
end		

endmodule