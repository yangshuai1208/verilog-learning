`timescale 1ns/1ps

module data_check_tb;

    
    reg [7:0] data;
    reg sel;

    wire [3:0] high_data;
    wire [3:0] low_data;
    wire parity;
    wire [3:0] result;

    
    data_check dut (
        .data(data),
        .sel(sel),
        .high_data(high_data),
        .low_data(low_data),
        .parity(parity),
        .result(result)
    );

    
    initial begin
        data = 8'b10110010;
        sel = 1;

        #10 sel = 0;

        #10 data = 8'b11110001;
        sel = 1;

        #10 data = 8'b00000000;
        sel = 0;

        #10 data = 8'b11111111;
        sel = 1;

        #10 $finish;
    end

  
    initial begin
        $monitor("data=%b sel=%b high=%b low=%b parity=%b result=%b",
                 data, sel, high_data, low_data, parity, result);
    end

endmodule