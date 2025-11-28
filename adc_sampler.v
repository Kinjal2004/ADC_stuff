module adc_sampler(
    input  wire clk,        // 100 MHz
    input  wire reset,
    input  wire enable,
    input  wire D0, D1,     // SDATA[1:0]
    output reg  SCLK,       // 5 MHz
    output reg  CS,
    output reg [15:0] Voltage_peak_time,
    output reg [15:0] Current_peak_time,
    output reg done
);

    // ----------------------------
    // REGISTERS
    // ----------------------------
    reg [15:0] sample_counter, time_counter;

    reg [11:0] max_v, max_i;
    reg [11:0] sample_v, sample_i;

    reg [3:0] counter;      // same as ad1_dual.counter
    reg sdataValid;         // same as ad1_dual.sdataValid

    reg [11:0] shift0, shift1;

    // ----------------------------
    // 50 kHz sample clock
    // ----------------------------
    reg [10:0] samp_div;
    reg samp_clk;

    always @(posedge clk or posedge reset) begin
        if(reset) begin
            samp_div <= 0;
            samp_clk <= 0;
        end else begin
            if(samp_div == 1999) begin
                samp_div <= 0;
                samp_clk <= 1;
            end else begin
                samp_div <= samp_div + 1;
                samp_clk <= 0;
            end
        end
    end

    // ----------------------------
    // 5 MHz SCLK
    // ----------------------------
    reg [3:0] spi_div;

    always @(posedge clk or posedge reset) begin
        if(reset) begin
            SCLK <= 0;
            spi_div <= 0;
        end else begin
            spi_div <= spi_div + 1;
            if(spi_div >= 10) begin
                spi_div <= 0;
                SCLK <= ~SCLK;
            end
        end
    end

    // ----------------------------
    // COUNTER increments on NEGEDGE SCLK (IMPORTANT!)
    // ----------------------------
    always @(negedge SCLK or posedge reset) begin
        if(reset)
            counter <= 0;
        else
            counter <= counter + 1;
    end

    // ----------------------------
    // sdataValid generation
    // Matches ad1_dual logic
    // ----------------------------
    always @(posedge clk or posedge reset) begin
        if(reset)
            sdataValid <= 0;
        else
            sdataValid <= (sdataValid | (counter == 4)) & ~CS;
    end

    // ----------------------------
    // SHIFT DATA exactly like ad1_dual
    // ----------------------------
    always @(posedge SCLK) begin
        if(sdataValid && counter != 0) begin
            shift0 <= {shift0[10:0], D0};
            shift1 <= {shift1[10:0], D1};
        end
    end

    // ----------------------------
    // FSM
    // ----------------------------
    reg [1:0] state;

    parameter IDLE        = 2'b00;
    parameter START       = 2'b01;
    parameter WAIT        = 2'b10;
    parameter DONE_STATE  = 2'b11;

    always @(posedge clk or posedge reset) begin
        if(reset) begin
            state <= IDLE;
            CS <= 1;
            done <= 0;

            sample_counter <= 0;
            time_counter <= 0;

            max_v <= 0;
            max_i <= 0;
            Voltage_peak_time <= 0;
            Current_peak_time <= 0;

            shift0 <= 0;
            shift1 <= 0;
            counter <= 0;
            sdataValid <= 0;

        end else if(enable) begin

            time_counter <= time_counter + 1;

            case(state)

            // ---------------------------------
            IDLE:
            // ---------------------------------
            begin
                done <= 0;
                if(samp_clk) begin
                    CS <= 0;          // begin conversion
                    counter <= 0;     // restart counter
                    sdataValid <= 0;
                    shift0 <= 0;
                    shift1 <= 0;
                    state <= START;
                end
            end

            // ---------------------------------
            START:  // now wait for sdataValid to turn on
            // ---------------------------------
            begin
                if(counter >= 15) begin
                    CS <= 1; // stop after 16 bits
                    state <= WAIT;
                end
            end

            // ---------------------------------
            WAIT:  // updating done; store sample
            // ---------------------------------
            begin
                sample_v <= shift0;
                sample_i <= shift1;

                // peak detect
                if(shift0 > max_v) begin
                    max_v <= shift0;
                    Voltage_peak_time <= time_counter;
                end

                if(shift1 > max_i) begin
                    max_i <= shift1;
                    Current_peak_time <= time_counter;
                end

                sample_counter <= sample_counter + 1;

                if(sample_counter >= 1000)
                    state <= DONE_STATE;
                else
                    state <= IDLE;
            end

            // ---------------------------------
            DONE_STATE:
            // ---------------------------------
            begin
                done <= 1;
                sample_counter <= 0;
                state <= IDLE;
            end

            endcase

        end else begin
            done <= 0;
            CS <= 1;
        end
    end

endmodule
