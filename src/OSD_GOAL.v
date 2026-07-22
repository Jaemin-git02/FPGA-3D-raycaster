`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 
// Design Name: 
// Module Name: OSD_GOAL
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


module OSD_GOAL(
    input wire clk_25m,
    input wire [9:0] pixel_x_d1, 
    input wire [9:0] pixel_y_d1, 
    output reg text_on           
);

    reg [7:0] font_rom [0:79];

    initial begin
        // G //
        font_rom[0]=8'h00; font_rom[1]=8'h3E; font_rom[2]=8'h61; font_rom[3]=8'h61;
        font_rom[4]=8'h60; font_rom[5]=8'h60; font_rom[6]=8'h6E; font_rom[7]=8'h61;
        font_rom[8]=8'h61; font_rom[9]=8'h61; font_rom[10]=8'h3E; font_rom[11]=8'h00;
        font_rom[12]=8'h00; font_rom[13]=8'h00; font_rom[14]=8'h00; font_rom[15]=8'h00;
        
        // O //
        font_rom[16]=8'h00; font_rom[17]=8'h3E; font_rom[18]=8'h61; font_rom[19]=8'h61;
        font_rom[20]=8'h61; font_rom[21]=8'h61; font_rom[22]=8'h61; font_rom[23]=8'h61;
        font_rom[24]=8'h61; font_rom[25]=8'h61; font_rom[26]=8'h3E; font_rom[27]=8'h00;
        font_rom[28]=8'h00; font_rom[29]=8'h00; font_rom[30]=8'h00; font_rom[31]=8'h00;
        
        // A //
        font_rom[32]=8'h00; font_rom[33]=8'h1C; font_rom[34]=8'h36; font_rom[35]=8'h63;
        font_rom[36]=8'h63; font_rom[37]=8'h7F; font_rom[38]=8'h63; font_rom[39]=8'h63;
        font_rom[40]=8'h63; font_rom[41]=8'h63; font_rom[42]=8'h63; font_rom[43]=8'h00;
        font_rom[44]=8'h00; font_rom[45]=8'h00; font_rom[46]=8'h00; font_rom[47]=8'h00;
        
        // L //
        font_rom[48]=8'h00; font_rom[49]=8'h60; font_rom[50]=8'h60; font_rom[51]=8'h60;
        font_rom[52]=8'h60; font_rom[53]=8'h60; font_rom[54]=8'h60; font_rom[55]=8'h60;
        font_rom[56]=8'h60; font_rom[57]=8'h60; font_rom[58]=8'h7F; font_rom[59]=8'h00;
        font_rom[60]=8'h00; font_rom[61]=8'h00; font_rom[62]=8'h00; font_rom[63]=8'h00;
        
        // ! //
        font_rom[64]=8'h00; font_rom[65]=8'h18; font_rom[66]=8'h18; font_rom[67]=8'h18;
        font_rom[68]=8'h18; font_rom[69]=8'h18; font_rom[70]=8'h18; font_rom[71]=8'h00;
        font_rom[72]=8'h00; font_rom[73]=8'h18; font_rom[74]=8'h18; font_rom[75]=8'h00;
        font_rom[76]=8'h00; font_rom[77]=8'h00; font_rom[78]=8'h00; font_rom[79]=8'h00;
    end

    wire in_text_area;
    assign in_text_area = (pixel_x_d1 >= 10'd240) && (pixel_x_d1 < 10'd400) && // X: 240~399 (160픽셀폭)
                           (pixel_y_d1 >= 10'd208) && (pixel_y_d1 < 10'd272);   // Y: 208~271 (64픽셀높이)

    wire [7:0] local_x = pixel_x_d1 - 10'd240;
    wire [7:0] local_y = pixel_y_d1 - 10'd208;
    
    reg [6:0] rom_addr_reg;
    reg [2:0] bit_addr_reg;
    reg in_area_reg1, in_area_reg2;

    always @(posedge clk_25m) begin
        if (in_text_area) begin
            rom_addr_reg <= {local_x[7:5], 4'b0} + local_y[5:2]; 
            bit_addr_reg <= local_x[4:2]; // 글자의 열 번호 (0~7)
        end
        in_area_reg1 <= in_text_area;

        if (in_area_reg1) begin
            text_on <= font_rom[rom_addr_reg][3'd7 - bit_addr_reg];
        end else begin
            text_on <= 1'b0;
        end
    end

endmodule
