`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 
// Design Name: 
// Module Name: ray_line_buffer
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


module ray_line_buffer (
    input wire clk,
    input wire we,                  
    input wire [7:0] write_addr,    
    input wire [15:0] din,          
    input wire [7:0] read_addr,     
    
    output reg [15:0] dout          
);

    reg [15:0] mem [0:159];

    always @(posedge clk) begin
        if (we) begin
            mem[write_addr] <= din;
        end
        dout <= mem[read_addr]; 
    end
endmodule
