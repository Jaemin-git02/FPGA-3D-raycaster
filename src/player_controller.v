`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date:
// Design Name: 
// Module Name: player_controller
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


module player_controller(
    input wire clk_25m,      
    input wire reset,
    input wire vsync_tick,   
    input wire btnC_pressed, 
    input wire sw1_ccw,      
    output wire [8:0] player_dir
);
    reg [15:0] acc;
    localparam SPEED = 16'd546; 

    always @(posedge clk_25m) begin
        if (reset) begin
            acc <= 16'd0;
        end 
       
        else if (vsync_tick && btnC_pressed) begin
            acc <= sw1_ccw ? acc - SPEED : acc + SPEED;
        end
    end

    assign player_dir = acc[15:7]; 
endmodule
