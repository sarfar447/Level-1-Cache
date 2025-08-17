`timescale 1ns / 1ps

module tb_simple_cache;

  // DUT signals
  reg clk;
  reg rst;
  reg [31:0] addr;
  reg [31:0] din;
  reg rd;
  reg wr;
  wire [31:0] dout;
  wire cache_hit;
  wire [7:0] hits;
  wire [7:0] misses;

  // Instantiate DUT
  simple_cache dut (
    .clk(clk),
    .rst(rst),
    .addr(addr),
    .din(din),
    .rd(rd),
    .wr(wr),
    .dout(dout),
    .cache_hit(cache_hit),
    .hits(hits),
    .misses(misses)
  );

  // Clock generation
  initial clk = 0;
  always #5 clk = ~clk;  // 10ns period

  // Tasks
  task reset_dut;
    begin
      rst = 1;
      rd = 0; wr = 0; addr = 0; din = 0;
      #20;
      rst = 0;
      #10;
    end
  endtask

  task do_read(input [31:0] address);
    begin
      @(negedge clk);
      addr = address;
      rd   = 1; wr = 0;
      @(negedge clk);
      rd   = 0;
      #10;
      $display("READ addr=0x%h -> dout=0x%h | hit=%b | hits=%0d misses=%0d",
                address, dout, cache_hit, hits, misses);
    end
  endtask

  task do_write(input [31:0] address, input [31:0] data);
    begin
      @(negedge clk);
      addr = address;
      din  = data;
      rd   = 0; wr = 1;
      @(negedge clk);
      wr   = 0;
      #10;
      $display("WRITE addr=0x%h data=0x%h | hit=%b | hits=%0d misses=%0d",
                address, data, cache_hit, hits, misses);
    end
  endtask

  // Stimulus
  initial begin
    $display("=== Starting simple_cache Testbench ===");
    reset_dut();

    // 1. First read -> MISS
    do_read(32'h0000_0000);

    // 2. Read same addr -> HIT
    do_read(32'h0000_0000);

    // 3. Read new addr -> MISS
    do_read(32'h0000_0004);

    // 4. Write to cached addr -> WRITE HIT
    do_write(32'h0000_0000, 32'h4352_ABCD);

    // 5. Read updated addr -> HIT, dout should be 0xDEAD_BEEF
    do_read(32'h0000_0000);

    // 6. Write to uncached addr -> WRITE MISS
    do_write(32'h0000_0010, 32'h1234_5678);

    // 7. Read that addr -> MISS (load from memory, which got updated to 0xCAFE_F00D)
    do_read(32'h0000_0010);

    // 8. Read again -> HIT, dout should be 0xCAFE_F00D
    do_read(32'h0000_0010);

    // 9. Stress test: fill all cache lines
    repeat (8) begin
      do_read($random % 40);
    end

    // 10. Conflict test (same index, different tag)
    do_read(32'h0000_0000);
    do_read(32'h2000_0000); // should replace same index, different tag

    $display("\n=== Testbench Finished ===");
    $display("Final Hits   = %0d", hits);
    $display("Final Misses = %0d", misses);

    $stop;
  end

endmodule
