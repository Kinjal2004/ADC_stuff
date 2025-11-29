module ad7991_reader(
    input  wire clk,
    input  wire reset,
    input  wire start,
    output reg  done,

    output reg [11:0] ch0,
    output reg [11:0] ch1,

    // I2C interface
    inout  wire sda,
    output wire scl
);

    reg i2c_start = 0;
    reg [7:0] config;
    reg phase = 0;

    wire i2c_done;
    wire busy;
    wire [15:0] rdata;

    i2c_master I2C(
        .clk(clk),
        .reset(reset),
        .start(i2c_start),
        .addr(7'h28),
        .rw(1),
        .wdata(config),
        .read_two_bytes(1),
        .busy(busy),
        .done(i2c_done),
        .rdata(rdata),
        .sda(sda),
        .scl(scl)
    );

    always @(posedge clk) begin
        done <= 0;
        i2c_start <= 0;

        case(phase)
        0: if(start) begin
            config <= 8'h10;   // CH0
            i2c_start <= 1;
            phase <= 1;
        end
        1: if(i2c_done) begin
            ch0 <= rdata[15:4];
            config <= 8'h20;   // CH1
            i2c_start <= 1;
            phase <= 2;
        end
        2: if(i2c_done) begin
            ch1 <= rdata[15:4];
            done <= 1;
            phase <= 0;
        end
        endcase
    end
endmodule
