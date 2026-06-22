`timescale 1ns/1ps
module traffic_tb;
reg clk=0, rst_btn=1;
reg veh_ns=0, veh_ew=0, ped=0, emer=0, night=0;
wire NS_G,NS_Y,NS_R,EW_G,EW_Y,EW_R,PW,PD;

top DUT(.clk_50m(clk), .rst_btn(rst_btn), .veh_ns_raw(veh_ns), .veh_ew_raw(veh_ew),
.ped_btn_raw(ped), .emergency_raw(emer), .night_raw(night),
.NS_G(NS_G),.NS_Y(NS_Y),.NS_R(NS_R),.EW_G(EW_G),.EW_Y(EW_Y),.EW_R(EW_R),
.PED_WALK(PW), .PED_DONT(PD));

always #5 clk = ~clk; // 100 MHz sim clock

// sanity: never both greens
always @(posedge clk) begin
if(NS_G && EW_G) begin
$display("ERROR: conflicting greens!"); $finish;
end
end

initial begin
$dumpfile("traffic.vcd"); $dumpvars(0,traffic_tb);
#100 rst_btn=0;
// simulate demand: EW vehicle and pedestrian press
#20000 veh_ew=1; #10000 veh_ew=0;
#15000 ped=1; #20000 ped=0;
// emergency pulse
#20000 emer=1; #20000 emer=0;
// night mode
#40000 night=1; #40000 night=0;
#200000 $finish;
end
endmodule