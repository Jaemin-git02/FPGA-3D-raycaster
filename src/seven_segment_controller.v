`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 
// Design Name: 
// Module Name: seven_segment_controller
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module seven_segment_controller(
    input wire clk,           
    input wire reset,
    input wire [3:0] min_10,  
    input wire [3:0] min_1,   
    input wire [3:0] sec_10,  
    input wire [3:0] sec_1,   
    input wire       dp_blink, 
    
    output reg [3:0] an,      
    output reg [6:0] seg,      
    output reg       dp        
);

    reg [15:0] refresh_counter;
    always @(posedge clk) begin
        if (reset) refresh_counter <= 16'd0;
        else refresh_counter <= refresh_counter + 1;
    end
    
    wire [1:0] led_activating_counter = refresh_counter[15:14];
    reg [3:0] current_digit;

    always @(*) begin
        case(led_activating_counter)
            2'b00: begin
                an = 4'b1110; current_digit = sec_1; dp = 1'b1;    
            end
            2'b01: begin
                an = 4'b1101; current_digit = sec_10; dp = 1'b1;    
            end
            2'b10: begin
                an = 4'b1011; 
                current_digit = min_1;
                dp = dp_blink;
            end
            2'b11: begin
                an = 4'b0111; current_digit = min_10; dp = 1'b1;    
            end
        endcase
    end

    always @(*) begin
        case(current_digit)
            4'd0: seg = 7'b1000000;
            4'd1: seg = 7'b1111001;
            4'd2: seg = 7'b0100100;
            4'd3: seg = 7'b0110000;
            4'd4: seg = 7'b0011001;
            4'd5: seg = 7'b0010010;
            4'd6: seg = 7'b0000010;
            4'd7: seg = 7'b1111000;
            4'd8: seg = 7'b0000000;
            4'd9: seg = 7'b0010000;
            default: seg = 7'b1111111;
        endcase
    end

endmodule
