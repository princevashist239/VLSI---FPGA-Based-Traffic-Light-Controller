module debounce_sync #(parameter integer TICKS=5) // TICKS * 100ms with 10Hz tick
(
  input  wire clk, rst_n, tick,    // 'tick' from clk_en
  input  wire async_in,
  output reg  pulse,               // 1-tick pulse on rising edge
  output reg  level                // debounced level
);
  
  // 2-FF synchronizer (FIXED: Added reset to prevent 'X' states in simulation)
  reg s1, s2; 
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      s1 <= 1'b0;
      s2 <= 1'b0;
    end else begin
      {s1, s2} <= {async_in, s1};
    end
  end

  // debounce counter
  reg [$clog2(TICKS+1)-1:0] db;
  reg stable;
  always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin db<=0; stable<=0; level<=0; pulse<=0; end
    else begin
      pulse<=0;
      if(tick) begin
        if(s2!=stable) begin 
            db<=db+1; 
            if(db==TICKS) begin stable<=s2; db<=0; end 
        end
        else db<=0;
        
        if(stable && !level) begin level<=1; pulse<=1; end
        else if(!stable) level<=0;
      end
    end
  end
endmodule