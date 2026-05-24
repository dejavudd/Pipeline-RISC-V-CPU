module fpga_top(
    input           sys_clk,      
    input           sys_rst, 
    input           sw_polarity,  
    output [7:0]    led,          
    output [7:0]    seg_sel,      
    output [7:0]    seg_led_0,    
    output [7:0]    seg_led_1     
);

    parameter TEST_MODE = 0;  

    // 1. 时钟分频
    reg [25:0] clk_cnt;
    reg        cpu_clk; 
    always @(posedge sys_clk) begin
        if (clk_cnt >= 25000000) begin 
            clk_cnt <= 0;
            cpu_clk <= ~cpu_clk;
        end else begin
            clk_cnt <= clk_cnt + 1;
        end
    end

    // 2. CPUimage.png
    wire [31:0] inst_addr, inst, data_addr, wdata;
    wire inst_ce, data_we, data_ce;
    
    riscv riscv0(
        .clk(cpu_clk),     
        .rst(1'b0),        
        .inst_addr_o(inst_addr), .inst_i(inst), .inst_ce_o(inst_ce),
        .data_ce_o(data_ce), .data_we_o(data_we), .data_addr_o(data_addr),
        .data_i(32'b0), .data_o(wdata)       
    );
    inst_mem inst_mem0(.ce(inst_ce), .addr(inst_addr), .inst(inst));

    // 3. 数据同步
    reg [7:0]  led_reg;
    reg [31:0] fib_data;
    always @(posedge cpu_clk) begin
        if (data_ce && data_we && (data_addr == 32'h10000000)) begin
            led_reg[6:0] <= wdata[6:0];
            fib_data     <= wdata; 
        end
        led_reg[7] <= ~led_reg[7]; 
    end
    assign led = led_reg;

    // 4. 决定显示内容
    wire [31:0] final_display_data;
    assign final_display_data = (TEST_MODE == 1) ? 32'h12345678 : fib_data;

    // 5. 数码管驱动
    wire [7:0] seg_code_raw;
    seg_driver u_seg(
        .clk(sys_clk),        
        .rst_n(1'b1),         
        .data_in(final_display_data), 
        .seg_sel(seg_sel),    
        .seg_led(seg_code_raw) 
    );


    assign seg_led_0 = seg_code_raw;  // 固定使用正确的极性
    assign seg_led_1 = seg_code_raw;

endmodule