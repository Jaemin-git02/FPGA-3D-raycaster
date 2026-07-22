`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date:
// Design Name: 
// Module Name: top_3d_raycaster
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


module top_3d_raycaster(
    input wire sys_clk, sys_rst,
    input wire BTNU, BTND, BTNL, BTNR, BTNC,
    input wire SW1, SW2,
    output wire hsync, vsync,
    output wire [3:0] vga_r, vga_g, vga_b,
    
    // 7-Segment Timer Ports
    output wire [3:0] an,
    output wire [6:0] seg,
    output wire dp
);

    // Clock & Reset //
    wire clk_25m, locked;
    clk_wiz_1 u_clk_wiz (.clk_out1(clk_25m), .reset(~sys_rst), .locked(locked), .clk_in1(sys_clk));
    wire reset = ~sys_rst || ~locked;
    
    
    // 푸시 버튼 입력 동기화 //
    reg btnu_d1, btnu_d2;
    reg btnd_d1, btnd_d2;
    reg btnl_d1, btnl_d2;
    reg btnr_d1, btnr_d2;
    reg btnc_d1, btnc_d2;

    always @(posedge clk_25m) begin
        if (reset) begin
            btnu_d1 <= 1'b0; btnu_d2 <= 1'b0;
            btnd_d1 <= 1'b0; btnd_d2 <= 1'b0;
            btnl_d1 <= 1'b0; btnl_d2 <= 1'b0;
            btnr_d1 <= 1'b0; btnr_d2 <= 1'b0;
            btnc_d1 <= 1'b0; btnc_d2 <= 1'b0;
        end else begin
            btnu_d1 <= BTNU; btnu_d2 <= btnu_d1;
            btnd_d1 <= BTND; btnd_d2 <= btnd_d1;
            btnl_d1 <= BTNL; btnl_d2 <= btnl_d1;
            btnr_d1 <= BTNR; btnr_d2 <= btnr_d1;
            btnc_d1 <= BTNC; btnc_d2 <= btnc_d1;
        end
    end

    wire btnu_sync = btnu_d2;
    wire btnd_sync = btnd_d2;
    wire btnl_sync = btnl_d2;
    wire btnr_sync = btnr_d2;
    wire btnc_sync = btnc_d2;


    // VGA 타이밍 유닛 // 
    wire video_on;
    wire [9:0] pixel_x, pixel_y;
    reg vsync_reg;
    always @(posedge clk_25m) vsync_reg <= vsync;
    wire vsync_tick = (~vsync_reg & vsync);

    vga_sync vga_unit(
        .clk_25m(clk_25m), .reset(reset), .hsync(hsync), .vsync(vsync),
        .video_on(video_on), .pixel_x(pixel_x), .pixel_y(pixel_y)
    );

    // 파이프라인 지연 동기화 (2클럭 지연) //
    reg video_on_d1, video_on_d2;
    reg [9:0] pixel_x_d1, pixel_y_d1, pixel_x_d2, pixel_y_d2;
    always @(posedge clk_25m) begin
        video_on_d1 <= video_on; video_on_d2 <= video_on_d1;
        pixel_x_d1 <= pixel_x; pixel_x_d2 <= pixel_x_d1;
        pixel_y_d1 <= pixel_y; pixel_y_d2 <= pixel_y_d1;
    end

    // 게임 상태 및 타이머 플래그 //
    reg game_started, game_won;
    wire any_btn_pressed = btnu_sync | btnd_sync | btnl_sync | btnr_sync | btnc_sync;
    localparam GOAL_X = 4'd9;
    localparam GOAL_Y = 4'd14;

    reg sw2_d1, sw2_d2;
    always @(posedge clk_25m) begin sw2_d1 <= SW2; sw2_d2 <= sw2_d1; end
    wire sw2_rising = (sw2_d1 && !sw2_d2);
    
    reg map_active;
    reg [8:0] map_timer; 

    always @(posedge clk_25m) begin
        if (reset) begin
            game_started <= 1'b0; game_won <= 1'b0;
            map_active <= 1'b0; map_timer <= 9'd0;
        end else begin
            if (any_btn_pressed && !map_active) game_started <= 1'b1;

            if (game_started && !map_active) begin
                if ((player_x_fixed[11:8] == GOAL_X) && (player_y_fixed[11:8] == GOAL_Y)) 
                    game_won <= 1'b1;
            end

            // 3초 타이머 작동 //
            if (sw2_rising && !map_active && !game_won) begin
                map_active <= 1'b1; map_timer <= 9'd180;
            end else if (map_active && vsync_tick) begin
                if (map_timer > 9'd0) map_timer <= map_timer - 1; else map_active <= 1'b0;
            end
        end
    end

    // 7-Segment 타이머 파이프라인 //
    wire [3:0] t_min_10, t_min_1, t_sec_10, t_sec_1;
    wire t_dp_blink;
    timer_counter speedrun_timer (
        .clk(clk_25m), .reset(reset), .vsync_tick(vsync_tick),
        .game_started(game_started), .game_won(game_won), 
        .min_10(t_min_10), .min_1(t_min_1), .sec_10(t_sec_10), .sec_1(t_sec_1),
        .dp_blink(dp_blink)
    );

    seven_segment_controller seg_driver (
        .clk(clk_25m), .reset(reset),
        .min_10(t_min_10), .min_1(t_min_1), .sec_10(t_sec_10), .sec_1(t_sec_1),
        .dp_blink(t_dp_blink), .an(an), .seg(seg), .dp(dp)
    );

    // 플레이어 움직임 제어 //
    wire rot_enable = (!map_active) && (!game_won);
    wire [8:0] player_dir;
    player_controller p_ctrl(
        .clk_25m(clk_25m), .reset(reset), .vsync_tick(vsync_tick),
        .btnC_pressed(BTNC && rot_enable), .sw1_ccw(SW1), .player_dir(player_dir)
    );

    wire signed [9:0] sin_mov, cos_mov;
    trig_lut_512 move_trig (.clk(clk_25m), .addr(player_dir), .s_out(sin_mov), .c_out(cos_mov));

    reg signed [15:0] player_x_fixed = 16'h01_80;
    reg signed [15:0] player_y_fixed = 16'h01_80;
    
    wire signed [15:0] sx = (16'sd10 * cos_mov) >>> 8; 
    wire signed [15:0] sy = (16'sd10 * sin_mov) >>> 8;
    wire signed [15:0] rx = (16'sd10 * sin_mov) >>> 8; 
    wire signed [15:0] ry = (16'sd10 * cos_mov) >>> 8;
    
    reg signed [15:0] dx, dy;
    reg signed [15:0] nx, ny;

    always @(*) begin
        dx = 0; dy = 0;
        nx = player_x_fixed; ny = player_y_fixed;
        
        if (rot_enable) begin 
            if (BTNU) begin dx = sx;  dy = sy;  end
            if (BTND) begin dx = -sx; dy = -sy; end
            if (BTNL) begin dx = rx;  dy = -ry; end
            if (BTNR) begin dx = -rx; dy = ry;  end
        end
        
        nx = player_x_fixed + dx;
        ny = player_y_fixed + dy;
    end

    // 레이캐스팅 엔진 및 BRAM 매핑 //
    wire [7:0] bram_addr_a; wire [1:0] bram_data_a;
    wire [7:0] ray_idx_w; wire [15:0] wall_dist_w; wire line_we;
    
    raycaster dda_engine (
        .clk(clk_25m), .reset(reset), .vsync_tick(vsync_tick),
        .player_x_fixed(player_x_fixed), .player_y_fixed(player_y_fixed), .player_dir(player_dir),
        .bram_addr_a(bram_addr_a), .bram_data_a(bram_data_a),
        .ray_index(ray_idx_w), .wall_dist_out(wall_dist_w), .line_we(line_we)
    );

    wire [9:0] map_local_x = pixel_x - 10'd192; 
    wire [9:0] map_local_y = pixel_y - 10'd112;
    wire [7:0] popup_map_addr = {map_local_y[7:4], map_local_x[7:4]};
    
    wire map_area_x = (pixel_x >= 10'd192) && (pixel_x < 10'd448);
    wire map_area_y = (pixel_y >= 10'd112) && (pixel_y < 10'd368);
    wire in_popup_map = map_active && map_area_x && map_area_y;

    wire signed [15:0] check_x = player_x_fixed + (dx * 3);
    wire signed [15:0] check_y = player_y_fixed + (dy * 3);
    
    wire [7:0] addr_b_mux = (video_on && in_popup_map) ? popup_map_addr : {check_y[11:8], check_x[11:8]};    
    wire [1:0] bram_data_b;

    maze_bram map_unit (
        .clk(clk_25m), .addr_a(bram_addr_a), .data_a(bram_data_a),
        .addr_b(addr_b_mux), .data_b(bram_data_b)
    );

    // 충돌 체크에 따른 위치 동기화 //
    always @(posedge clk_25m) begin
        if (reset) begin 
            player_x_fixed <= 16'h01_80; 
            player_y_fixed <= 16'h01_80; 
        end 
        else if (vsync_tick && bram_data_b != 2'b01) begin 
            player_x_fixed <= nx; 
            player_y_fixed <= ny; 
        end
    end

    wire [15:0] wall_dist_render;
    ray_line_buffer line_buf (
        .clk(clk_25m), .we(line_we), .write_addr(ray_idx_w), .din(wall_dist_w),
        .read_addr(pixel_x >> 2), .dout(wall_dist_render)
    );

    // 3D 렌더러 복도 출력 //
    wire [3:0] r_3d, g_3d, b_3d;
    
    wire [15:0] safe_wall_dist = (wall_dist_render <= 16'd1) ? 16'd255 : wall_dist_render;
    
    vga_3d_renderer renderer (
        .clk_25m(clk_25m), .video_on(video_on_d1), .pixel_x(pixel_x_d1), .pixel_y(pixel_y_d1),
        .wall_dist(safe_wall_dist), .win_effect(1'b0),
        .vga_r(r_3d), .vga_g(g_3d), .vga_b(b_3d)
    );

    // GOAL! 문자 출력 //
    wire goal_text_pixel;
    OSD_GOAL goal_osd_unit (.clk_25m(clk_25m), .pixel_x_d1(pixel_x_d1), .pixel_y_d1(pixel_y_d1), .text_on(goal_text_pixel));

    wire in_small_map_d1 = (pixel_x_d1 < 10'd64) && (pixel_y_d1 < 10'd64) && !map_active;
    wire map_area_x_d1 = (pixel_x_d1 >= 10'd192) && (pixel_x_d1 < 10'd448);
    wire map_area_y_d1 = (pixel_y_d1 >= 10'd112) && (pixel_y_d1 < 10'd368);
    wire in_popup_map_d1 = map_active && map_area_x_d1 && map_area_y_d1;

    wire [7:0] px_loc = in_popup_map_d1 ? (pixel_x_d1 - 10'd192) : pixel_x_d1[7:0];
    wire [7:0] py_loc = in_popup_map_d1 ? (pixel_y_d1 - 10'd112) : pixel_y_d1[7:0];

    wire [7:0] p_x = in_popup_map_d1 ? player_x_fixed[11:4] : 8'd32;
    wire [7:0] p_y = in_popup_map_d1 ? player_y_fixed[11:4] : 8'd32;

    wire signed [15:0] raw_off_x = (16'sd12 * cos_mov) >>> 8;
    wire signed [15:0] raw_off_y = (16'sd12 * sin_mov) >>> 8;
    wire [7:0] eye_x = p_x + raw_off_x[7:0];
    wire [7:0] eye_y = p_y + raw_off_y[7:0];

    wire is_player_px = (px_loc >= p_x - 8'd1) && (px_loc <= p_x + 8'd1) && (py_loc >= p_y - 8'd1) && (py_loc <= p_y + 8'd1);
    wire is_eye_px    = (px_loc >= eye_x - 8'd1) && (px_loc <= eye_x + 8'd1) && (py_loc >= eye_y - 8'd1) && (py_loc <= eye_y + 8'd1);
    
    // 벽 판정 //
    wire is_wall = (bram_data_b == 2'b01);
    
    wire [3:0] bg_dim_r = r_3d >> 1; 
    wire [3:0] bg_dim_g = g_3d >> 1; 
    wire [3:0] bg_dim_b = b_3d >> 1;

    // ?좌측 방향맵, 미니맵  두 모드의 렌더링 MUX 분리 //
    wire [3:0] r_mid = 
        in_small_map_d1 ? (is_eye_px ? 4'hF : (is_player_px ? 4'h0 : 4'h0)) :
        in_popup_map_d1 ? (is_player_px ? 4'h0 : (is_wall ? 4'hA : 4'h0)) :
        (map_active ? bg_dim_r : r_3d);

    wire [3:0] g_mid = 
        in_small_map_d1 ? (is_eye_px ? 4'hF : (is_player_px ? 4'hF : 4'h0)) : // 노랑(F,F,0), 초록(0,F,0)
        in_popup_map_d1 ? (is_player_px ? 4'hF : (is_wall ? 4'hA : 4'h0)) :
        (map_active ? bg_dim_g : g_3d);

    wire [3:0] b_mid = 
        in_small_map_d1 ? 4'h0 :
        in_popup_map_d1 ? 4'h0 :
        (map_active ? bg_dim_b : b_3d);

    reg [3:0] r_final, g_final, b_final;
    always @(posedge clk_25m) begin r_final <= r_mid; g_final <= g_mid; b_final <= b_mid; end

    // 최종 출력 MUX //
    assign vga_r = (!video_on_d2) ? 4'h0 : (game_won) ? (goal_text_pixel ? 4'hF : 4'h0) : r_final;
    assign vga_g = (!video_on_d2) ? 4'h0 : (game_won) ? (goal_text_pixel ? 4'hC : 4'h0) : g_final;
    assign vga_b = (!video_on_d2) ? 4'h0 : (game_won) ? (goal_text_pixel ? 4'h0 : 4'h0) : b_final;

endmodule