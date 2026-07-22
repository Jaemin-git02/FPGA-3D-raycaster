`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 
// Design Name: 
// Module Name: raycaster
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


module raycaster (
    input wire clk,
    input wire reset,
    input wire vsync_tick,      
    
    // 플레이어 상태 //
    input wire [15:0] player_x_fixed, 
    input wire [15:0] player_y_fixed, 
    input wire [8:0]  player_dir,     

    // BRAM 맵 데이터 읽기 //
    output reg [7:0] bram_addr_a,
    input wire [1:0] bram_data_a,

    // 출력 포트 //
    output reg [7:0]  ray_index,      
    output reg [15:0] wall_dist_out,  
    output reg        line_we,        
    output reg        game_win        
);

    // 1. DDA 역수 LUT 연결 //
    wire [8:0] ray_angle;
    wire [23:0] lut_delta_x, lut_delta_y; // 16.8 포맷 (총 24비트)

    dda_lut_512 dda_unit (
        .clk(clk),
        .addr(ray_angle),
        .delta_dist_x(lut_delta_x),
        .delta_dist_y(lut_delta_y)
    );

    //  각도 및 초기 파라미터 계산 //
    reg [7:0] ray_cnt; // 0 ~ 159
    
    wire [9:0] raw_angle = (player_dir - 10'd40) + (ray_cnt >> 1);
    assign ray_angle = raw_angle[8:0]; // 512 넘어가면 자동 래핑

    wire is_ray_right = (ray_angle < 9'd128 || ray_angle > 9'd384);
    wire is_ray_down  = (ray_angle > 9'd0   && ray_angle < 9'd256);

    wire [7:0] frac_x = player_x_fixed[7:0];
    wire [7:0] frac_y = player_y_fixed[7:0];

    //  FSM 레지스터 및 가산 와이어 선언 //
    reg [23:0] sideDistX, sideDistY;   // 16.8 포맷
    reg [23:0] deltaDistX, deltaDistY; // 16.8 포맷
    
    reg [3:0] mapX, mapY; 
    reg stepX, stepY;     
    reg side;             

    wire [23:0] sub_dist_x = sideDistX - deltaDistX;
    wire [23:0] sub_dist_y = sideDistY - deltaDistY;
    
    wire [23:0] safe_delta_x = (lut_delta_x == 24'd0) ? 24'hFFFFFF : lut_delta_x;
    wire [23:0] safe_delta_y = (lut_delta_y == 24'd0) ? 24'hFFFFFF : lut_delta_y;

    // 상태 머신 정의 //
    reg [2:0] state;
    localparam S_IDLE       = 3'd0;
    localparam S_INIT_RAY   = 3'd1;
    localparam S_LUT_WAIT   = 3'd2;
    localparam S_DDA_SETUP  = 3'd3;
    localparam S_DDA_LOOP   = 3'd4;
    localparam S_BRAM_WAIT  = 3'd5;
    localparam S_CALC_DIST  = 3'd6;

    // 레이캐스팅 FSM //
    always @(posedge clk) begin
        if (reset) begin
            state <= S_IDLE;
            line_we <= 1'b0;
            ray_cnt <= 8'd0;
            bram_addr_a <= 8'd0;
            sideDistX <= 24'd0; sideDistY <= 24'd0;
            deltaDistX <= 24'd0; deltaDistY <= 24'd0;
            mapX <= 4'd0; mapY <= 4'd0;
            stepX <= 1'b0; stepY <= 1'b0;
            side <= 1'b0;
            ray_index <= 8'd0;
            wall_dist_out <= 16'd0;
            game_win <= 1'b0; // [추가] 리셋 시 승리 신호 초기화
        end else begin
            line_we <= 1'b0; 

            case (state)
                S_IDLE: begin
                    if (vsync_tick) begin
                        ray_cnt <= 8'd0;
                        state <= S_INIT_RAY;
                    end
                end

                S_INIT_RAY: begin
                    mapX <= player_x_fixed[11:8];
                    mapY <= player_y_fixed[11:8];
                    state <= S_LUT_WAIT;
                end

                S_LUT_WAIT: begin
                    state <= S_DDA_SETUP;
                end

                S_DDA_SETUP: begin
                    deltaDistX <= safe_delta_x;
                    deltaDistY <= safe_delta_y;

                    if (is_ray_right) begin
                        stepX <= 1'b1;
                        sideDistX <= ((32'd256 - frac_x) * safe_delta_x) >> 8; 
                    end else begin
                        stepX <= 1'b0;
                        sideDistX <= ((frac_x == 8'd0 ? 32'd256 : {24'd0, frac_x}) * safe_delta_x) >> 8;
                    end

                    if (is_ray_down) begin
                        stepY <= 1'b1;
                        sideDistY <= ((32'd256 - frac_y) * safe_delta_y) >> 8; 
                    end else begin
                        stepY <= 1'b0;
                        sideDistY <= ((frac_y == 8'd0 ? 32'd256 : {24'd0, frac_y}) * safe_delta_y) >> 8;
                    end
                    
                    state <= S_DDA_LOOP;
                end

                S_DDA_LOOP: begin
                    if (sideDistX < sideDistY) begin
                        sideDistX <= sideDistX + deltaDistX; 
                        
                        mapX <= stepX ? (mapX + 4'd1) : (mapX - 4'd1);
                        side <= 1'b0; 
                        bram_addr_a <= {mapY, (stepX ? (mapX + 4'd1) : (mapX - 4'd1))};
                    end else begin
                        sideDistY <= sideDistY + deltaDistY; 
                        
                        mapY <= stepY ? (mapY + 4'd1) : (mapY - 4'd1);
                        side <= 1'b1; 
                        bram_addr_a <= {(stepY ? (mapY + 4'd1) : (mapY - 4'd1)), mapX};
                    end
                    state <= S_BRAM_WAIT;
                end

                S_BRAM_WAIT: begin
                    state <= S_CALC_DIST;
                end

                S_CALC_DIST: begin
                    if (bram_data_a != 2'b00) begin 
                        ray_index <= ray_cnt;
                        
                        // 💡 골인 지점 감지: 벽이 아닌 골인 블록일 때만 game_win 활성화
                        if (bram_data_a == 2'b10) begin
                            game_win <= 1'b1;
                        end

                        wall_dist_out <= side ? 
                                         {1'b1, (bram_data_a == 2'b10), sub_dist_y[13:0]} : 
                                         {1'b0, (bram_data_a == 2'b10), sub_dist_x[13:0]};
                        line_we <= 1'b1; 

                        if (ray_cnt == 8'd159) begin
                            state <= S_IDLE; 
                        end else begin
                            ray_cnt <= ray_cnt + 1;
                            state <= S_INIT_RAY;
                        end
                    end else begin
                        state <= S_DDA_LOOP;
                    end
                end
                
                default: state <= S_IDLE;
            endcase
        end 
    end

endmodule
