// Simple CPU-side request to APB master bridge.
//
// CPU-side protocol:
//   * Assert req with address, write, and write_data.
//   * Keep req asserted and its payload stable until ready is high.
//   * A read result is available in read_data when ready is high.
//
// APB reset is active-low; this module accepts the pipeline's active-high rst.
module APB_Bridge (
    input  wire        clk,
    input  wire        rst,

    input  wire        req,
    input  wire        write,
    input  wire [31:0] address,
    input  wire [31:0] write_data,
    
    output wire        ready,
    output wire [31:0] read_data,
    output reg         error,

    output reg  [31:0] PADDR,
    output reg         PSEL,
    output reg         PENABLE,
    output reg         PWRITE,
    output reg  [31:0] PWDATA,
    input  wire        PREADY,
    input  wire [31:0] PRDATA,
    input  wire        PSLVERR
);

    localparam [1:0] ST_IDLE   = 2'd0;
    localparam [1:0] ST_SETUP  = 2'd1;
    localparam [1:0] ST_ACCESS = 2'd2;

    reg [1:0] state;
    reg [31:0] read_data_q;
    // Completion is the APB access handshake. PSLVERR is captured for
    // visibility in error; the request still completes on a slave error.
    assign ready = (state == ST_ACCESS) && PREADY;
    // Present the current APB read value before the completion edge.
    assign read_data = (ready && !PWRITE) ? PRDATA : read_data_q;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= ST_IDLE;
            PADDR     <= 32'd0;
            PSEL      <= 1'b0;
            PENABLE   <= 1'b0;
            PWRITE    <= 1'b0;
            PWDATA    <= 32'd0;
            read_data_q <= 32'd0;
            error     <= 1'b0;
        end
        else begin
            case (state)
                ST_IDLE: begin
                    PSEL    <= 1'b0;
                    PENABLE <= 1'b0;
                    if (req) begin
                        PADDR     <= address;
                        PWRITE    <= write;
                        PWDATA    <= write_data;
                        PSEL      <= 1'b1;
                        error     <= 1'b0;
                        state     <= ST_SETUP;
                    end
                end

                ST_SETUP: begin
                    // APB setup phase: PSEL high, PENABLE low.
                    PSEL    <= 1'b1;
                    PENABLE <= 1'b1;
                    state   <= ST_ACCESS;
                end

                ST_ACCESS: begin
                    // Hold all APB controls until the selected slave is ready.
                    PSEL    <= 1'b1;
                    PENABLE <= 1'b1;
                    if (PREADY) begin
                        if (!PWRITE)
                            read_data_q <= PRDATA;
                        error     <= PSLVERR;
                        PSEL      <= 1'b0;
                        PENABLE   <= 1'b0;
                        state     <= ST_IDLE;
                    end
                end

                default: begin
                    state   <= ST_IDLE;
                    PSEL    <= 1'b0;
                    PENABLE <= 1'b0;
                end
            endcase
        end
    end

endmodule
