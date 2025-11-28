module display_driver(
    input  wire       clk,
    input  wire       reset,
    input  wire [9:0] value,  // 0-100
    output reg        CA, CB, CC, CD, CE, CF, CG, DP,
    output reg [7:0]  AN,
    output reg        done
);

    reg [3:0] digit1, digit0;

    // Combinational binary-to-decimal for 0-100
    always @(*) begin
        if(value >= 100) begin
            digit1 = 1;
            digit0 = 0;
        end else begin
            digit1 = value / 10; // tens
            digit0 = value - digit1*10; // units
        end
    end

    // 7-segment encoding (common cathode, segments 1 = ON)
    task display_digit(input [3:0] digit);
        begin
            case(digit)
                0: {CA,CB,CC,CD,CE,CF,CG} = 7'b1111110;
                1: {CA,CB,CC,CD,CE,CF,CG} = 7'b0110000;
                2: {CA,CB,CC,CD,CE,CF,CG} = 7'b1101101;
                3: {CA,CB,CC,CD,CE,CF,CG} = 7'b1111001;
                4: {CA,CB,CC,CD,CE,CF,CG} = 7'b0110011;
                5: {CA,CB,CC,CD,CE,CF,CG} = 7'b1011011;
                6: {CA,CB,CC,CD,CE,CF,CG} = 7'b1011111;
                7: {CA,CB,CC,CD,CE,CF,CG} = 7'b1110000;
                8: {CA,CB,CC,CD,CE,CF,CG} = 7'b1111111;
                9: {CA,CB,CC,CD,CE,CF,CG} = 7'b1111011;
                default: {CA,CB,CC,CD,CE,CF,CG} = 7'b0000000;
            endcase
        end
    endtask

    // Simple two-digit multiplexing
    reg sel; // toggle between tens and units
    always @(posedge clk or posedge reset) begin
        if(reset) begin
            AN <= 8'b11111111;
            DP <= 0;
            done <= 0;
            sel <= 0;
        end else begin
            sel <= ~sel;
            if(sel) begin
                AN <= 8'b11111110; // display tens
                display_digit(digit1);
            end else begin
                AN <= 8'b11111101; // display units
                display_digit(digit0);
            end
            DP <= 0;
            done <= 1;
        end
    end

endmodule
