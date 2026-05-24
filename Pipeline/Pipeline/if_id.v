module PC_ID(
    input      wire        clk,
    input      wire        rst,
    input      wire[5:0]   stall,
    input      wire        flush, // Added flush
    input      wire[31:0]  ifPC,
    input      wire[31:0]  ifInst,
    input      wire        Predict_i,
    output     reg         Predict_o,
    output     reg[31:0]   idPC,
    output     reg[31:0]   idInst
);


    always @ (posedge clk or posedge rst) begin
        if (rst) 
            idPC <= 32'b0; 
        else if (flush) begin
            idPC <= 32'b0; 
        end
        else if (stall[1] == 1'b1) begin
            idPC <= idPC; 
        end
        else if (stall[1] == 1'b0) begin
            idPC <= ifPC;
        end
    end


    always @ (posedge clk or posedge rst) begin
        if (rst) 
            idInst <= 32'b0; 
        else if (flush) begin
            idInst <= 32'b0; 
        end
        else if (stall[1] == 1'b1) begin
            idInst <= idInst; 
        end
        else if (stall[1] == 1'b0) begin
            idInst <= ifInst;
        end
    end

    always @ (posedge clk or posedge rst) begin
        if (rst) 
            Predict_o <= 1'b0; 
        else if (flush) begin
            Predict_o <= 1'b0;
        end
        else if (stall[1] == 1'b1) begin
            Predict_o <= Predict_o;
        end
        else if (stall[1] == 1'b0) begin
            Predict_o <= Predict_i;
        end
    end
    
endmodule