
module apb_uart #(
    parameter integer CLK_FREQ = 50_000_000,
    parameter integer BAUD     = 115200,
    parameter [31:0] BASE_ADDR = 32'h0000_0000
)(
    input  wire        PCLK,
    input  wire        PRESETn,

    input  wire [31:0] PADDR,
    input  wire        PSEL,
    input  wire        PENABLE,
    input  wire        PWRITE,
    input  wire [31:0] PWDATA,

    output wire        PREADY,
    output reg  [31:0] PRDATA,
    output wire        PSLVERR,

    output reg         uart_tx,
    input  wire        uart_rx
);

    // =========================================================
    // 1. PARAMETERS AND REGISTER MAP
    // =========================================================

    localparam integer DEFAULT_DIV =
        (CLK_FREQ + BAUD/2) / BAUD;

    localparam [7:0] ADDR_TX_DATA  = 8'h00;
    localparam [7:0] ADDR_RX_DATA  = 8'h04;
    localparam [7:0] ADDR_STATUS   = 8'h08;
    localparam [7:0] ADDR_BAUD_DIV = 8'h0C;
    localparam [7:0] ADDR_CONTROL  = 8'h10;

    localparam [31:0] MIN_BAUD_DIV = 32'd50;
    localparam [31:0] MAX_BAUD_DIV = 32'd5208;

    // =========================================================
    // 2. APB ADDRESS DECODE
    // =========================================================

    wire [7:0] addr_offset = PADDR[7:0];

    wire addr_hit =
        (PADDR[31:8] == BASE_ADDR[31:8]);

    wire addr_valid =
        addr_hit &&
        ((addr_offset == ADDR_TX_DATA)  ||
         (addr_offset == ADDR_RX_DATA)  ||
         (addr_offset == ADDR_STATUS)   ||
         (addr_offset == ADDR_BAUD_DIV) ||
         (addr_offset == ADDR_CONTROL));

    wire invalid_baud_write =
        PWRITE &&
        (addr_offset == ADDR_BAUD_DIV) &&
        ((PWDATA < MIN_BAUD_DIV) || (PWDATA > MAX_BAUD_DIV));

    reg tx_pending;
    reg [31:0] control_reg;

    // With the UART disabled a pending byte never drains, so waiting for it
    // would hang the bus. Reject the write with PSLVERR instead.
    wire blocked_tx_write =
        PWRITE &&
        (addr_offset == ADDR_TX_DATA) &&
        tx_pending && !control_reg[0];

    wire invalid_access =
        !addr_valid || invalid_baud_write || blocked_tx_write;

    wire apb_access =
        PSEL && PENABLE;

    // =========================================================
    // 3. APB HANDSHAKE
    // =========================================================

    wire tx_busy;

    assign PREADY =
        (apb_access &&
         !invalid_access &&
         PWRITE &&
         (addr_offset == ADDR_TX_DATA) &&
         tx_pending) ? 1'b0 : 1'b1;

    assign PSLVERR =
        apb_access &&
        PREADY &&
        invalid_access;

    wire apb_done =
        PSEL && PENABLE && PREADY;

    wire apb_write =
        apb_done && PWRITE && !PSLVERR;

    wire apb_read =
        apb_done && !PWRITE && !PSLVERR;

    // =========================================================
    // 4. CONTROL AND STATUS REGISTERS
    // =========================================================

    reg [31:0] baud_div_reg;

    reg rx_overrun;
    reg framing_error;
    reg parity_error;

    wire uart_enable =
        control_reg[0];

    wire parity_enable =
        control_reg[1];

    wire parity_odd =
        control_reg[2];

    wire status_write =
        apb_write && (addr_offset == ADDR_STATUS);

    // CONTROL:
    // bit 0: UART Enable
    // bit 1: Parity Enable
    // bit 2: Parity Type (0: Even, 1: Odd)

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            baud_div_reg <= DEFAULT_DIV;
            control_reg  <= 32'h0000_0001;
        end
        else if (apb_write) begin
            case (addr_offset)

                ADDR_BAUD_DIV: begin
                        baud_div_reg <= PWDATA;
                end

                ADDR_CONTROL: begin
                        control_reg <= {29'd0, PWDATA[2:0]};
                end

                default: begin
                end

            endcase
        end
    end

    // =========================================================
    // 5. TX SIGNALS AND STATE MACHINE DECLARATION
    // =========================================================

    localparam [2:0]
        TX_IDLE   = 3'd0,
        TX_START  = 3'd1,
        TX_DATA   = 3'd2,
        TX_PARITY = 3'd3,
        TX_STOP   = 3'd4;

    reg [2:0] tx_state;

    reg [7:0] tx_data_reg;
    reg [7:0] tx_shift;

    reg [2:0] tx_bit_index;

    reg [31:0] tx_clk_cnt;
    reg [31:0] tx_div_latched;

    reg tx_parity_enable;
    reg tx_parity_odd;
    reg tx_parity_bit;

    wire tx_load =
        (tx_state == TX_IDLE) &&
        tx_pending &&
        uart_enable;

    assign tx_busy =
        (tx_state != TX_IDLE) || tx_pending;

    wire tx_write =
        apb_write &&
        (addr_offset == ADDR_TX_DATA);

    // =========================================================
    // 6. TX BUFFER MANAGEMENT
    // =========================================================

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            tx_data_reg <= 8'd0;
        end
        else if (tx_write) begin
            tx_data_reg <= PWDATA[7:0];
        end
    end

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            tx_pending <= 1'b0;
        end
        else begin
            if (tx_load)
                tx_pending <= 1'b0;
            else if (tx_write)
                tx_pending <= 1'b1;
        end
    end

    // =========================================================
    // 7. UART TRANSMITTER
    // =========================================================

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            tx_state         <= TX_IDLE;
            tx_shift         <= 8'd0;
            tx_bit_index     <= 3'd0;

            tx_clk_cnt       <= 32'd0;
            tx_div_latched   <= DEFAULT_DIV;

            tx_parity_enable <= 1'b0;
            tx_parity_odd    <= 1'b0;
            tx_parity_bit    <= 1'b0;

            uart_tx          <= 1'b1;
        end
        else begin
            case (tx_state)

                // ---------------------------------------------
                // IDLE
                // ---------------------------------------------

                TX_IDLE: begin
                    uart_tx    <= 1'b1;
                    tx_clk_cnt <= 32'd0;

                    if (tx_load) begin
                        tx_shift       <= tx_data_reg;
                        tx_div_latched <= baud_div_reg;

                        tx_parity_enable <= parity_enable;
                        tx_parity_odd    <= parity_odd;

                        tx_parity_bit <=
                            parity_odd ? ~^tx_data_reg :
                                          ^tx_data_reg;

                        uart_tx      <= 1'b0;
                        tx_bit_index <= 3'd0;
                        tx_state     <= TX_START;
                    end
                end

                // ---------------------------------------------
                // START BIT
                // ---------------------------------------------

                TX_START: begin
                    if (tx_clk_cnt >= tx_div_latched - 1'b1) begin
                        tx_clk_cnt <= 32'd0;

                        uart_tx  <= tx_shift[0];
                        tx_shift <= {1'b0, tx_shift[7:1]};

                        tx_bit_index <= 3'd0;
                        tx_state     <= TX_DATA;
                    end
                    else begin
                        tx_clk_cnt <= tx_clk_cnt + 1'b1;
                    end
                end

                // ---------------------------------------------
                // DATA BITS
                // ---------------------------------------------

                TX_DATA: begin
                    if (tx_clk_cnt >= tx_div_latched - 1'b1) begin
                        tx_clk_cnt <= 32'd0;

                        if (tx_bit_index == 3'd7) begin
                            if (tx_parity_enable) begin
                                uart_tx  <= tx_parity_bit;
                                tx_state <= TX_PARITY;
                            end
                            else begin
                                uart_tx  <= 1'b1;
                                tx_state <= TX_STOP;
                            end
                        end
                        else begin
                            uart_tx  <= tx_shift[0];
                            tx_shift <= {1'b0, tx_shift[7:1]};

                            tx_bit_index <= tx_bit_index + 1'b1;
                        end
                    end
                    else begin
                        tx_clk_cnt <= tx_clk_cnt + 1'b1;
                    end
                end

                // ---------------------------------------------
                // PARITY BIT
                // ---------------------------------------------

                TX_PARITY: begin
                    if (tx_clk_cnt >= tx_div_latched - 1'b1) begin
                        tx_clk_cnt <= 32'd0;

                        uart_tx  <= 1'b1;
                        tx_state <= TX_STOP;
                    end
                    else begin
                        tx_clk_cnt <= tx_clk_cnt + 1'b1;
                    end
                end

                // ---------------------------------------------
                // STOP BIT
                // ---------------------------------------------

                TX_STOP: begin
                    if (tx_clk_cnt >= tx_div_latched - 1'b1) begin
                        tx_clk_cnt <= 32'd0;

                        uart_tx  <= 1'b1;
                        tx_state <= TX_IDLE;
                    end
                    else begin
                        tx_clk_cnt <= tx_clk_cnt + 1'b1;
                    end
                end

                default: begin
                    tx_state   <= TX_IDLE;
                    uart_tx    <= 1'b1;
                    tx_clk_cnt <= 32'd0;
                end

            endcase
        end
    end

    // =========================================================
    // 8. RX SYNCHRONIZER
    // =========================================================

    reg rx_sync1;
    reg rx_sync2;

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            rx_sync1 <= 1'b1;
            rx_sync2 <= 1'b1;
        end
        else begin
            rx_sync1 <= uart_rx;
            rx_sync2 <= rx_sync1;
        end
    end

    // =========================================================
    // 9. RX SIGNALS AND STATE MACHINE DECLARATION
    // =========================================================

    localparam [2:0]
        RX_IDLE   = 3'd0,
        RX_START  = 3'd1,
        RX_DATA   = 3'd2,
        RX_PARITY = 3'd3,
        RX_STOP   = 3'd4;

    reg [2:0] rx_state;

    reg [7:0] rx_shift;
    reg [7:0] rx_data_reg;

    reg [2:0] rx_bit_index;

    reg [31:0] rx_clk_cnt;
    reg [31:0] rx_div_latched;

    reg rx_parity_enable;
    reg rx_parity_odd;

    reg rx_valid;

    wire [31:0] rx_half_div =
        rx_div_latched >> 1;

    // =========================================================
    // 10. RX TIMING AND ERROR DETECTION
    // =========================================================

    wire rx_frame_done =
        uart_enable &&
        (rx_state == RX_STOP) &&
        (rx_clk_cnt >= rx_div_latched - 1'b1);

    wire rx_parity_sample =
        uart_enable &&
        (rx_state == RX_PARITY) &&
        (rx_clk_cnt >= rx_div_latched - 1'b1);

    wire rx_parity_bad =
        rx_sync2 !=
        (rx_parity_odd ? ~^rx_shift : ^rx_shift);

    wire rx_data_read =
        apb_read &&
        (addr_offset == ADDR_RX_DATA) &&
        rx_valid;

    // =========================================================
    // 11. RX DATA BUFFER MANAGEMENT
    // =========================================================

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            rx_data_reg <= 8'd0;
            rx_valid    <= 1'b0;
            rx_overrun  <= 1'b0;
        end
        else begin

            // CPU reads the received byte.
            if (rx_data_read)
                rx_valid <= 1'b0;

            // Clear overrun flag using W1C.
            if (status_write && PWDATA[5])
                rx_overrun <= 1'b0;

            // A valid stop bit completes a received frame.
            if (rx_frame_done && rx_sync2) begin
                if (!rx_valid || rx_data_read) begin
                    rx_data_reg <= rx_shift;
                    rx_valid    <= 1'b1;
                end
                else begin
                    rx_overrun <= 1'b1;
                end
            end
        end
    end

    // =========================================================
    // 12. UART RECEIVER
    // =========================================================

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            rx_state         <= RX_IDLE;

            rx_shift         <= 8'd0;
            rx_bit_index     <= 3'd0;

            rx_clk_cnt       <= 32'd0;
            rx_div_latched   <= DEFAULT_DIV;

            rx_parity_enable <= 1'b0;
            rx_parity_odd    <= 1'b0;
        end
        else begin

            if (!uart_enable) begin
                rx_state   <= RX_IDLE;
                rx_clk_cnt <= 32'd0;
            end
            else begin

                case (rx_state)

                    // -----------------------------------------
                    // IDLE
                    // -----------------------------------------

                    RX_IDLE: begin
                        rx_clk_cnt <= 32'd0;

                        if (!rx_sync2) begin
                            rx_state       <= RX_START;
                            rx_div_latched <= baud_div_reg;

                            rx_parity_enable <= parity_enable;
                            rx_parity_odd    <= parity_odd;
                        end
                    end

                    // -----------------------------------------
                    // START BIT: SAMPLE AT HALF BIT
                    // -----------------------------------------

                    RX_START: begin
                        if (rx_clk_cnt >= rx_half_div - 1'b1) begin
                            rx_clk_cnt <= 32'd0;

                            if (!rx_sync2) begin
                                rx_state     <= RX_DATA;
                                rx_bit_index <= 3'd0;
                            end
                            else begin
                                rx_state <= RX_IDLE;
                            end
                        end
                        else begin
                            rx_clk_cnt <= rx_clk_cnt + 1'b1;
                        end
                    end

                    // -----------------------------------------
                    // DATA BITS
                    // -----------------------------------------

                    RX_DATA: begin
                        if (rx_clk_cnt >= rx_div_latched - 1'b1) begin
                            rx_clk_cnt <= 32'd0;

                            rx_shift[rx_bit_index] <= rx_sync2;

                            if (rx_bit_index == 3'd7) begin
                                if (rx_parity_enable)
                                    rx_state <= RX_PARITY;
                                else
                                    rx_state <= RX_STOP;
                            end
                            else begin
                                rx_bit_index <= rx_bit_index + 1'b1;
                            end
                        end
                        else begin
                            rx_clk_cnt <= rx_clk_cnt + 1'b1;
                        end
                    end

                    // -----------------------------------------
                    // PARITY BIT
                    // -----------------------------------------

                    RX_PARITY: begin
                        if (rx_clk_cnt >= rx_div_latched - 1'b1) begin
                            rx_clk_cnt <= 32'd0;
                            rx_state   <= RX_STOP;
                        end
                        else begin
                            rx_clk_cnt <= rx_clk_cnt + 1'b1;
                        end
                    end

                    // -----------------------------------------
                    // STOP BIT
                    // -----------------------------------------

                    RX_STOP: begin
                        if (rx_clk_cnt >= rx_div_latched - 1'b1) begin
                            rx_clk_cnt <= 32'd0;
                            rx_state   <= RX_IDLE;
                        end
                        else begin
                            rx_clk_cnt <= rx_clk_cnt + 1'b1;
                        end
                    end

                    default: begin
                        rx_state   <= RX_IDLE;
                        rx_clk_cnt <= 32'd0;
                    end

                endcase
            end
        end
    end

    // =========================================================
    // 13. UART ERROR FLAGS
    // =========================================================

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            framing_error <= 1'b0;
            parity_error  <= 1'b0;
        end
        else begin

            // Clear framing error using W1C.
            if (status_write && PWDATA[6])
                framing_error <= 1'b0;

            // Clear parity error using W1C.
            if (status_write && PWDATA[7])
                parity_error <= 1'b0;

            // Set has priority over software clear.
            if (rx_frame_done && !rx_sync2)
                framing_error <= 1'b1;

            if (rx_parity_sample && rx_parity_bad)
                parity_error <= 1'b1;
        end
    end

    // =========================================================
    // 14. APB READ DATA
    // =========================================================

    always @(*) begin
        PRDATA = 32'd0;

        if (PSEL && !PWRITE && addr_hit) begin

            case (addr_offset)

                ADDR_RX_DATA: begin
                    PRDATA = rx_valid ?
                             {24'd0, rx_data_reg} : 32'd0;
                end

                ADDR_STATUS: begin
                    PRDATA = {
                        24'd0,
                        parity_error,   // bit 7
                        framing_error,  // bit 6
                        rx_overrun,     // bit 5
                        rx_valid,       // bit 4
                        tx_busy,        // bit 3
                        3'b000          // bits 2:0
                    };
                end

                ADDR_BAUD_DIV: begin
                    PRDATA = baud_div_reg;
                end

                ADDR_CONTROL: begin
                    PRDATA = control_reg;
                end

                default: begin
                    PRDATA = 32'd0;
                end

            endcase
        end
    end

endmodule
