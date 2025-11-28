module top(
    input wire clk,
    input wire reset,
    input wire D0, D1,
    output wire SCLK, CS,
    output wire [2:0] cap_state_leds,
    output wire CA, CB, CC, CD, CE, CF, CG, DP,
    output wire [7:0] AN
);

    reg [2:0] state;
    reg [2:0] S0, S1, S2, S3, S4;

    // assign state values
    initial begin
        S0 = 3'b000;
        S1 = 3'b001;
        S2 = 3'b010;
        S3 = 3'b011;
        S4 = 3'b100;
    end


    wire [15:0] peak_time_voltage, peak_time_current;
    wire done_adc;
    wire [9:0] pf_x100;
    wire done_pf;
    wire [2:0] cap_state;
    wire done_caps;
    wire done_disp;

    // ADC sampler
    adc_sampler adc(
        .clk(clk),
        .reset(reset),
        .enable(state==S1),
        .D0(D0), .D1(D1),
        .SCLK(SCLK), .CS(CS),
        .Voltage_peak_time(peak_time_voltage),
        .Current_peak_time(peak_time_current),
        .done(done_adc)
    );

    // PF calculation
    pf_calc pf(
        .clk(clk),
        .reset(reset),
        .enable(state==S2),
        .peak_v(peak_time_voltage),
        .peak_i(peak_time_current),
        .pf_x100(pf_x100),
        .done(done_pf)
    );

    // Capacitor control
    cap_control caps(
        .pf_x100(pf_x100),
        .reset(reset),
        .cap_state(cap_state),
        .done(done_caps)
    );
    assign cap_state_leds = cap_state;

    // Display
    display_driver disp(
        .clk(clk),
        .reset(reset),
        .value(pf_x100),
        .CA(CA), .CB(CB), .CC(CC), .CD(CD),
        .CE(CE), .CF(CF), .CG(CG), .DP(DP),
        .AN(AN),
        .done(done_disp)
    );

    // FSM
    always @(posedge clk or posedge reset) begin
        if(reset)
            state <= S0;
        else begin
            case(state)
                S0: state <= S1;
                S1: if(done_adc) state <= S2;
                S2: if(done_pf) state <= S3;
                S3: if(done_caps) state <= S4;
                S4: if(done_disp) state <= S1;
                default: state <= S0;
            endcase
        end
    end

endmodule
