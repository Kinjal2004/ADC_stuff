module i2c_master #(
    parameter CLK_FREQ = 100_000_000,   // FPGA clock
    parameter I2C_FREQ = 100_000       // target SCL
)(
    input  wire clk,
    input  wire reset,

    // Transaction control
    input  wire start,
    input  wire [6:0] addr,        // 7-bit I2C address
    input  wire rw,                // 0 = write, 1 = read
    input  wire [7:0] wdata,       // single byte write
    input  wire read_two_bytes,    // AD7991 always returns 2 bytes

    output reg  [15:0] rdata,      // 2 bytes captured
    output reg  busy,
    output reg  done,
    output reg  error,

    inout wire sda,
    output wire scl
);

    // ----------------------------------------------------
    // Clock divider for SCL
    // ----------------------------------------------------
    localparam DIVIDER = CLK_FREQ / (I2C_FREQ * 2);
    reg [15:0] clk_cnt = 0;
    reg scl_int = 1'b1;

    always @(posedge clk or posedge reset) begin
        if(reset) begin
            clk_cnt <= 0;
            scl_int <= 1;
        end else begin
            if(clk_cnt == DIVIDER) begin
                clk_cnt <= 0;
                scl_int <= ~scl_int;
            end else begin
                clk_cnt <= clk_cnt + 1;
            end
        end
    end

    assign scl = scl_int;

    // ----------------------------------------------------
    // SDA direction handling
    // ----------------------------------------------------
    reg sda_out = 1'b1;
    reg sda_oe  = 1'b0;   // 1 = drive SDA, 0 = release

    assign sda = sda_oe ? sda_out : 1'bz;
    wire sda_in = sda;

    // ----------------------------------------------------
    // FSM
    // ----------------------------------------------------
    localparam IDLE  = 0,
               START = 1,
               ADDR  = 2,
               RWBIT = 3,
               ACK1  = 4,
               WRITE = 5,
               ACK2  = 6,
               READ1 = 7,
               READ2 = 8,
               STOP  = 9;

    reg [3:0] state = IDLE;
    reg [3:0] bitcnt;
    reg [15:0] shift;

    always @(posedge scl_int or posedge reset) begin
        if(reset) begin
            state <= IDLE;
            busy  <= 0;
            done  <= 0;
            error <= 0;
            sda_oe <= 0;
        end else begin
            done <= 0;

            case(state)
            IDLE: begin
                busy <= 0;
                if(start) begin
                    busy <= 1;
                    sda_oe <= 1;
                    sda_out <= 0;     // START
                    shift <= {addr, rw};
                    bitcnt <= 7;
                    state <= ADDR;
                end
            end

            ADDR: begin
                sda_out <= shift[7];
                shift <= {shift[6:0], 1'b0};
                if(bitcnt == 0)
                    state <= ACK1;
                else
                    bitcnt <= bitcnt - 1;
            end

            ACK1: begin
                sda_oe <= 0;
                if(sda_in == 1) error <= 1;
                sda_oe <= 1;
                if(!rw) begin
                    // WRITE
                    shift <= wdata;
                    bitcnt <= 7;
                    state <= WRITE;
                end else begin
                    // READ
                    sda_oe <= 0;
                    bitcnt <= 7;
                    state <= READ1;
                end
            end

            WRITE: begin
                sda_oe <= 1;
                sda_out <= shift[7];
                shift <= {shift[6:0],1'b0};
                if(bitcnt == 0)
                    state <= ACK2;
                else
                    bitcnt <= bitcnt - 1;
            end

            ACK2: begin
                sda_oe <= 0;
                if(sda_in == 1) error <= 1;
                if(read_two_bytes) begin
                    sda_oe <= 0;
                    bitcnt <= 7;
                    state <= READ1;
                end else begin
                    state <= STOP;
                end
            end

            READ1: begin
                shift[15:8] <= {shift[14:8], sda_in};
                if(bitcnt == 0) begin
                    bitcnt <= 7;
                    state <= READ2;
                end else
                    bitcnt <= bitcnt - 1;
            end

            READ2: begin
                shift[7:0] <= {shift[6:0], sda_in};
                if(bitcnt == 0) begin
                    rdata <= shift;
                    state <= STOP;
                end else
                    bitcnt <= bitcnt - 1;
            end

            STOP: begin
                sda_oe <= 1;
                sda_out <= 0;
                sda_out <= 1;
                state <= IDLE;
                busy <= 0;
                done <= 1;
            end

            endcase
        end
    end
endmodule
