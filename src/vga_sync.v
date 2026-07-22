`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date:
// Design Name: 
// Module Name: vga_sync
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


module vga_sync(
    input wire clk_25m,       
    input wire reset,
    output reg hsync,
    output reg vsync,
    output wire video_on,
    output wire [9:0] pixel_x,
    output wire [9:0] pixel_y
);

    // VGA 640x480 타이밍 파라미터 //
    localparam HD = 640; 
    localparam HF = 16;  
    localparam HS = 96;  
    localparam HB = 48;  
    localparam HT = 800; 

    localparam VD = 480; 
    localparam VF = 10;  
    localparam VS = 2;   
    localparam VB = 33;  
    localparam VT = 525; 

    reg [9:0] h_count, v_count;

    // 가로/세로 카운터 //
    always @(posedge clk_25m or posedge reset) begin
        if (reset) begin
            h_count <= 0;
            v_count <= 0;
        end else begin
            if (h_count == HT - 1) begin
                h_count <= 0;
                if (v_count == VT - 1)
                    v_count <= 0;
                else
                    v_count <= v_count + 1;
            end else begin
                h_count <= h_count + 1;
            end
        end
    end

    // 싱크 신호 생성 (Active Low) //
    always @(posedge clk_25m) begin
        hsync <= ~((h_count >= HD + HF) && (h_count < HD + HF + HS));
        vsync <= ~((v_count >= VD + VF) && (v_count < VD + VF + VS));
    end

    assign video_on = (h_count < HD) && (v_count < VD);
    assign pixel_x = h_count;
    assign pixel_y = v_count;

endmodule

