`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 
// Design Name: 
// Module Name: vga_3d_renderer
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
module vga_3d_renderer(
    input wire clk_25m,
    input wire video_on,
    input wire [9:0] pixel_x,
    input wire [9:0] pixel_y,
    input wire [15:0] wall_dist,     
    input wire win_effect,           
    
    output reg [3:0] vga_r,
    output reg [3:0] vga_g,
    output reg [3:0] vga_b
);

    wire [7:0] ray_idx = pixel_x >> 2; 
    
    wire is_y_side = wall_dist[15];
    wire is_goal   = wall_dist[14]; 
    
    wire [13:0] actual_dist = wall_dist[13:0];

    wire [7:0] dist_smooth = (actual_dist[13] != 1'b0) ? 8'd255 : actual_dist[12:5];
    
    wire [7:0] safe_index = (dist_smooth == 8'd0) ? 8'd1 : dist_smooth;
    
    reg [9:0] height_lut [0:255];
    integer i;
    integer temp_h;

    initial begin
        height_lut[0] = 10'd1023;
        for (i = 1; i < 256; i = i + 1) begin
            temp_h = 1024 / i; 
            if (temp_h > 1023) height_lut[i] = 10'd1023;
            else height_lut[i] = temp_h;
        end
    end

    wire [9:0] wall_height = height_lut[safe_index];
    wire [9:0] wall_top    = (wall_height >= 10'd480) ? 10'd0   : (10'd240 - (wall_height >> 1));
    wire [9:0] wall_bottom = (wall_height >= 10'd480) ? 10'd479 : (10'd240 + (wall_height >> 1));

    // 동적 명암 계산
    wire [3:0] fade_level = (dist_smooth > 8'd100) ? 4'd12 : dist_smooth[6:3];
    reg [3:0] wall_r, wall_g, wall_b;

    always @(*) begin
        if (is_goal) begin
            if (is_y_side) begin
                wall_r = (4'hA > fade_level) ? (4'hA - fade_level) : 4'h1;
                wall_g = (4'h8 > fade_level) ? (4'h8 - fade_level) : 4'h1;
                wall_b = 4'h0;
            end else begin
                wall_r = (4'hF > fade_level) ? (4'hF - fade_level) : 4'h2;
                wall_g = (4'hD > fade_level) ? (4'hD - fade_level) : 4'h2;
                wall_b = 4'h0;
            end
        end else begin
            if (is_y_side) begin
                wall_r = 4'h0;
                wall_g = 4'h0;
                wall_b = (4'hA > fade_level) ? (4'hA - fade_level) : 4'h1; 
            end else begin
                wall_r = 4'h0;
                wall_g = (4'h5 > (fade_level >> 1)) ? (4'h5 - (fade_level >> 1)) : 4'h0; 
                wall_b = (4'hF > fade_level) ? (4'hF - fade_level) : 4'h2; 
            end
        end
    end

    // 최종 VGA 출력 조합 //
    always @(*) begin
        if (!video_on) begin
            vga_r = 4'h0; vga_g = 4'h0; vga_b = 4'h0;
        end else if (win_effect) begin
            vga_r = 4'hF; 
            vga_g = 4'hC; 
            vga_b = (pixel_x[5] ^ pixel_y[5]) ? 4'h2 : 4'h8; 
        end else begin
            if (pixel_y < wall_top) begin
                vga_r = 4'h2; vga_g = 4'h2; vga_b = 4'h2;
            end else if (pixel_y >= wall_top && pixel_y <= wall_bottom) begin
                vga_r = wall_r; vga_g = wall_g; vga_b = wall_b;
            end else begin
                vga_r = 4'h3; vga_g = 4'h2; vga_b = 4'h1;
            end
        end
    end

endmodule