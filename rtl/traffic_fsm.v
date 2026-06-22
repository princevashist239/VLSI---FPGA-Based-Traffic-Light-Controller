`include "params.vh"
module traffic_fsm #(
parameter MAIN_IS_NS = 1,        
parameter TICK_HZ     = 10
)(
input  wire clk, rst_n, tick,
input  wire veh_ns, veh_ew, ped_pulse, emergency, night_mode,
output reg  ns_g, ns_y, ns_r,
output reg  ew_g, ew_y, ew_r,
output reg  ped_walk, ped_dontwalk
);
typedef enum logic [3:0] {
S_NS_G=0, S_NS_Y, S_ALL_RED1, S_EW_G, S_EW_Y, S_ALL_RED2,
S_PED_WALK, S_PED_CLEAR, S_EMERG_ALL_RED, S_NIGHT_FLASH
} state_t;
state_t s, s_n;
// Latches & timers
reg ped_req_latched;
reg [15:0] wait_ticks; reg start_t; wire busy_t;
timer u_t(.clk(clk),.rst_n(rst_n),.tick(tick),.start(start_t),.ticks_to_run(wait_ticks),.busy(busy_t));
// time helpers (convert seconds->ticks)
function [15:0] SEC(input integer s); SEC = s*(TICK_HZ); endfunction;
function [15:0] MS (input integer ms); MS  = (ms*TICK_HZ)/1000; endfunction;

// Pedestrian request latch on pulse
always @(posedge clk or negedge rst_n)
if(!rst_n) ped_req_latched <= 1'b0;
else if(ped_pulse) ped_req_latched <= 1'b1;
else if(s==S_PED_CLEAR) ped_req_latched <= 1'b0;

// State register
always @(posedge clk or negedge rst_n) begin
if(!rst_n) s <= S_NS_G;
else if(emergency) s <= S_EMERG_ALL_RED;
else if(night_mode) s <= S_NIGHT_FLASH;
else s <= s_n;
end

// Next-state and timer control
always @* begin
// defaults
s_n = s; start_t = 1'b0; wait_ticks = 16'd0;
// outputs default 
{ns_g,ns_y,ns_r, ew_g,ew_y,ew_r, ped_walk,ped_dontwalk} = 8'b0;

unique case (s)
S_NS_G: begin
{ns_g, ew_r, ped_dontwalk} = 3'b111;
if(!busy_t) begin start_t=1'b1; wait_ticks=SEC(`T_GREEN_MIN_S); end
// after min green, allow exit on (no veh_ns OR ped_req OR veh_ew)
if(!busy_t && (ped_req_latched || veh_ew)) s_n = S_NS_Y;
end
S_NS_Y: begin
{ns_y, ew_r, ped_dontwalk} = 3'b111;
if(!busy_t) begin start_t=1'b1; wait_ticks=SEC(`T_YELLOW_S); end
if(!busy_t && wait_ticks==0) s_n = S_ALL_RED1;
end
S_ALL_RED1: begin
{ns_r, ew_r, ped_dontwalk} = 3'b111;
if(!busy_t) begin start_t=1'b1; wait_ticks=SEC(`T_ALLRED_S); end
else if(!busy_t) s_n = state_t'(ped_req_latched ? S_PED_WALK : S_EW_G); // Added cast here
end
S_EW_G: begin
{ew_g, ns_r, ped_dontwalk} = 3'b111;
if(!busy_t) begin start_t=1'b1; wait_ticks=SEC(`T_GREEN_MIN_S); end
if(!busy_t && (ped_req_latched || veh_ns)) s_n = S_EW_Y;
end
S_EW_Y: begin
{ew_y, ns_r, ped_dontwalk} = 3'b111;
if(!busy_t) begin start_t=1'b1; wait_ticks=SEC(`T_YELLOW_S); end
if(!busy_t && wait_ticks==0) s_n = S_ALL_RED2;
end
S_ALL_RED2: begin
{ns_r, ew_r, ped_dontwalk} = 3'b111;
if(!busy_t) begin start_t=1'b1; wait_ticks=SEC(`T_ALLRED_S); end
if(!busy_t) s_n = state_t'(ped_req_latched ? S_PED_WALK : S_NS_G); // Added cast here
end
S_PED_WALK: begin
{ns_r, ew_r, ped_walk} = 3'b111;
if(!busy_t) begin start_t=1'b1; wait_ticks=SEC(`T_WALK_S); end
if(!busy_t && wait_ticks==0) s_n = S_PED_CLEAR;
end
S_PED_CLEAR: begin
{ns_r, ew_r, ped_dontwalk} = 3'b111;
if(!busy_t) begin start_t=1'b1; wait_ticks=SEC(`T_ALLRED_S); end
if(!busy_t) s_n = S_NS_G; // resume cycle
end
S_EMERG_ALL_RED: begin
{ns_r, ew_r, ped_dontwalk} = 3'b111;
end
S_NIGHT_FLASH: begin
ped_dontwalk = 1'b1;
if(MAIN_IS_NS) begin
ns_y = tick; ns_r = ~tick; 
ew_r = tick; ew_y = ~tick;
end else begin
ew_y = tick; ew_r = ~tick;
ns_r = tick; ns_y = ~tick;
end
end
default: s_n = S_NS_G;
endcase
end
endmodule