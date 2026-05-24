module seg_driver(
    input             clk,      // 100MHz 系统时钟
    input             rst_n,    
    input      [31:0] data_in,  // 要显示的数据
    output reg [7:0]  seg_sel,  // 位选
    output reg [7:0]  seg_led   // 段选
);

    // 1. 二进制转十进制BCD (最多显示8位十进制：99999999)
    reg [3:0] bcd [7:0];  // 8个BCD码，每个4位
    integer i;
    reg [31:0] temp;
    
    always @(*) begin
        // 初始化
        temp = data_in;
        for (i = 0; i < 8; i = i + 1) begin
            bcd[i] = 4'd0;
        end
        
        // 提取每一位十进制数字（从个位到千万位）
        bcd[0] = temp % 10;  // 个位
        temp = temp / 10;
        bcd[1] = temp % 10;  // 十位
        temp = temp / 10;
        bcd[2] = temp % 10;  // 百位
        temp = temp / 10;
        bcd[3] = temp % 10;  // 千位
        temp = temp / 10;
        bcd[4] = temp % 10;  // 万位
        temp = temp / 10;
        bcd[5] = temp % 10;  // 十万位
        temp = temp / 10;
        bcd[6] = temp % 10;  // 百万位
        temp = temp / 10;
        bcd[7] = temp % 10;  // 千万位
    end

    // 2. 扫描时钟生成 (约 500Hz)
    reg [19:0] cnt;
    wire       scan_tick;
    
    assign scan_tick = (cnt == 200000); 

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) cnt <= 0;
        else if (scan_tick) cnt <= 0;
        else cnt <= cnt + 1;
    end

    // 3. 扫描位置计数 (0-7)
    reg [2:0] scan_idx;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) scan_idx <= 0;
        else if (scan_tick) scan_idx <= scan_idx + 1;
    end

    // 4. 获取当前位的BCD数字（左边高位，右边低位）
    reg [3:0] hex_digit;
    always @(*) begin
        case (scan_idx)
            3'd0: hex_digit = bcd[7];   // 最左边（千万位）
            3'd1: hex_digit = bcd[6];   // 百万位
            3'd2: hex_digit = bcd[5];   // 十万位
            3'd3: hex_digit = bcd[4];   // 万位
            3'd4: hex_digit = bcd[3];   // 千位
            3'd5: hex_digit = bcd[2];   // 百位
            3'd6: hex_digit = bcd[1];   // 十位
            3'd7: hex_digit = bcd[0];   // 最右边（个位）
        endcase
    end

    // 5. 段选译码 (十进制显示，只需要0-9)
    reg [7:0] seg_decode;
    always @(*) begin
        case (hex_digit)
            4'h0: seg_decode = 8'h3F; // 0
            4'h1: seg_decode = 8'h06; // 1
            4'h2: seg_decode = 8'h5B; // 2
            4'h3: seg_decode = 8'h4F; // 3
            4'h4: seg_decode = 8'h66; // 4
            4'h5: seg_decode = 8'h6D; // 5
            4'h6: seg_decode = 8'h7D; // 6
            4'h7: seg_decode = 8'h07; // 7
            4'h8: seg_decode = 8'h7F; // 8
            4'h9: seg_decode = 8'h6F; // 9
            default: seg_decode = 8'h00; // 其他情况显示空白
        endcase
    end

    // 6. 输出逻辑
    always @(posedge clk) begin
        // 位选逻辑：高电平选中
        case (scan_idx)
            3'd0: seg_sel <= 8'b00000001; 
            3'd1: seg_sel <= 8'b00000010;
            3'd2: seg_sel <= 8'b00000100;
            3'd3: seg_sel <= 8'b00001000;
            3'd4: seg_sel <= 8'b00010000;
            3'd5: seg_sel <= 8'b00100000;
            3'd6: seg_sel <= 8'b01000000;
            3'd7: seg_sel <= 8'b10000000;
        endcase
        
        // 段选输出
        seg_led <= seg_decode;
    end

endmodule