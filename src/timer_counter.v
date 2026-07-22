`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 
// Design Name: 
// Module Name: timer_counter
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


module timer_counter(
    input wire clk,
    input wire reset,
    input wire vsync_tick,     
    input wire game_started,  
    input wire game_won,      
    
    output reg [3:0] min_10,
    output reg [3:0] min_1,
    output reg [3:0] sec_10,
    output reg [3:0] sec_1,
    output reg       dp_blink 
);

    reg [5:0] tick_cnt; 
    reg [5:0] raw_sec;  
    reg [5:0] raw_min;  

    always @(posedge clk) begin
        if (reset) begin
            tick_cnt <= 6'd0;
            sec_1    <= 4'd0;
            sec_10   <= 4'd0;
            min_1    <= 4'd0;
            min_10   <= 4'd0;
            dp_blink <= 1'b0;
        end 
        else if (vsync_tick && game_started && !game_won) begin 
            
                 if (tick_cnt == 6'd29 || tick_cnt == 6'd59) begin
                     dp_blink <= ~dp_blink; 
                 end

                    // 1초가 도래했을 때의 연쇄 카운팅 //
                    if (tick_cnt == 6'd59) begin
                    tick_cnt <= 6'd0;
                
                    if (sec_1 == 4'd9) begin
                        sec_1 <= 4'd0;
                            if (sec_10 == 4'd5) begin
                            sec_10 <= 4'd0;
                        
                                if (min_1 == 4'd9) begin
                                min_1 <= 4'd0;                            
                  
                                    if (min_10 == 4'd5) begin
                                        min_10 <= 4'd0;
                                    end else begin
                                        min_10 <= min_10 + 1; // 분 10의 자리 증가
                                    end
                            
                                end else begin
                                    min_1 <= min_1 + 1; // 분 1의 자리 증가
                                end
                        
                            end else begin
                                sec_10 <= sec_10 + 1; // 초 10의 자리 증가
                            end
                    
                    end else begin
                        sec_1 <= sec_1 + 1; // 초 1의 자리 증가
                    end
                
                end else begin
                    tick_cnt <= tick_cnt + 1; // 60Hz 프레임 카운트 증가
                end
            end
        end

endmodule