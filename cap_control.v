module cap_control(
    input  wire        clk,
    input  wire        reset,
    input  wire [9:0]  pf_x100,
    output reg  [2:0]  cap_state,
    output reg         done
);

    reg [2:0] next_cap_state;

    always @(*) begin
        // compute next state combinationally
        if (pf_x100 < 97)
            next_cap_state = 3'b111;
        else if (pf_x100 < 99)
            next_cap_state = 3'b011;
        else
            next_cap_state = 3'b001;
    end

    always @(posedge clk or posedge reset) begin
        if(reset) begin
            cap_state <= 3'b000;
            done      <= 1'b0;
        end else begin
            cap_state <= next_cap_state;
            done      <= 1'b1;
        end
    end

endmodule
