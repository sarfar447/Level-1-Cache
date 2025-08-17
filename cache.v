`timescale 1ns / 1ps

module simple_cache (
    input  wire        clk,
    input  wire        rst,
    input  wire [31:0] addr,
    input  wire [31:0] din,
    input  wire        rd,
    input  wire        wr,
    output reg  [31:0] dout,
    output wire        cache_hit,
    output reg  [7:0]  hits,
    output reg  [7:0]  misses
);

    // Cache parameters
    parameter TOTAL_BYTES   = 32;
    parameter LINE_BYTES    = 4;
    parameter LINE_COUNT    = 8;
    parameter TAG_BITS      = 26;

    // Cache storage
    reg [TAG_BITS-1:0] tag_store [0:LINE_COUNT-1];
    reg [31:0] data_store [0:LINE_COUNT-1];
    reg line_valid [0:LINE_COUNT-1];

    // Simple ROM model
    reg [31:0] memory [0:39];
    integer i;
    initial begin
        for (i=0; i<40; i=i+1) begin
            memory[i] = i * 32'h4;
        end
    end

    // Address breakdown
    wire [2:0] idx = addr[4:2];
    wire [TAG_BITS-1:0] tag_in = addr[31:5];

    // Cache hit logic
    assign cache_hit = line_valid[idx] && (tag_store[idx] == tag_in);

    // FSM states (Verilog style)
    localparam S_IDLE  = 2'b00;
    localparam S_LOAD  = 2'b01;
    localparam S_WRITE = 2'b10;

    reg [1:0] cur_state;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i=0; i<LINE_COUNT; i=i+1) begin
                line_valid[i] <= 1'b0;
                tag_store[i]  <= 0;
                data_store[i] <= 0;
            end
            hits    <= 0;
            misses  <= 0;
            dout    <= 0;
            cur_state <= S_IDLE;
        end else begin
            case (cur_state)
                S_IDLE: begin
                    if (rd) begin
                        if (cache_hit) begin
                            dout <= data_store[idx];
                            hits <= hits + 1;
                        end else begin
                            cur_state <= S_LOAD;
                            misses <= misses + 1;
                        end
                    end else if (wr) begin
                        if (cache_hit) begin
                            data_store[idx] <= din;
                        end
                        cur_state <= S_WRITE;
                    end
                end

                S_LOAD: begin
                    data_store[idx] <= memory[addr[31:2]];
                    tag_store[idx]  <= tag_in;
                    line_valid[idx] <= 1'b1;
                    dout <= memory[addr[31:2]];
                    cur_state <= S_IDLE;
                end

                S_WRITE: begin
                    memory[addr[31:2]] <= din;
                    cur_state <= S_IDLE;
                end
            endcase
        end
    end
endmodule
