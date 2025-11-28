module pf_calc(
    input  wire clk,
    input  wire reset,
    input  wire enable,
    input  wire [15:0] peak_v,
    input  wire [15:0] peak_i,
    output reg  [9:0] pf_x100,
    output reg  done
);

    reg signed [15:0] dT;
    reg signed [15:0] phase;
    reg [9:0] cos_table [0:100];

    // cos table: index 0 = -50 deg, index 100 = +50 deg
    initial begin
        cos_table[0]  = 64;
        cos_table[1]  = 66;
        cos_table[2]  = 67;
        cos_table[3]  = 68;
        cos_table[4]  = 69;
        cos_table[5]  = 71;
        cos_table[6]  = 72;
        cos_table[7]  = 73;
        cos_table[8]  = 74;
        cos_table[9]  = 75;
        cos_table[10] = 77;
        cos_table[11] = 78;
        cos_table[12] = 79;
        cos_table[13] = 80;
        cos_table[14] = 81;
        cos_table[15] = 82;
        cos_table[16] = 83;
        cos_table[17] = 84;
        cos_table[18] = 85;
        cos_table[19] = 86;
        cos_table[20] = 87;
        cos_table[21] = 88;
        cos_table[22] = 89;
        cos_table[23] = 90;
        cos_table[24] = 91;
        cos_table[25] = 91;
        cos_table[26] = 92;
        cos_table[27] = 93;
        cos_table[28] = 94;
        cos_table[29] = 94;
        cos_table[30] = 94;
        cos_table[31] = 95;
        cos_table[32] = 95;
        cos_table[33] = 96;
        cos_table[34] = 96;
        cos_table[35] = 96;
        cos_table[36] = 97;
        cos_table[37] = 97;
        cos_table[38] = 98;
        cos_table[39] = 98;
        cos_table[40] = 98;
        cos_table[41] = 99;
        cos_table[42] = 99;
        cos_table[43] = 99;
        cos_table[44] = 100;
        cos_table[45] = 100;
        cos_table[46] = 100;
        cos_table[47] = 100;
        cos_table[48] = 100;
        cos_table[49] = 100;
        cos_table[50] = 100; // 0 deg
        cos_table[51] = 100;
        cos_table[52] = 100;
        cos_table[53] = 100;
        cos_table[54] = 100;
        cos_table[55] = 100;
        cos_table[56] = 99;
        cos_table[57] = 99;
        cos_table[58] = 99;
        cos_table[59] = 99;
        cos_table[60] = 98;
        cos_table[61] = 98;
        cos_table[62] = 98;
        cos_table[63] = 97;
        cos_table[64] = 97;
        cos_table[65] = 96;
        cos_table[66] = 96;
        cos_table[67] = 96;
        cos_table[68] = 95;
        cos_table[69] = 95;
        cos_table[70] = 94;
        cos_table[71] = 94;
        cos_table[72] = 94;
        cos_table[73] = 93;
        cos_table[74] = 92;
        cos_table[75] = 91;
        cos_table[76] = 91;
        cos_table[77] = 90;
        cos_table[78] = 89;
        cos_table[79] = 88;
        cos_table[80] = 87;
        cos_table[81] = 86;
        cos_table[82] = 85;
        cos_table[83] = 84;
        cos_table[84] = 83;
        cos_table[85] = 82;
        cos_table[86] = 81;
        cos_table[87] = 80;
        cos_table[88] = 79;
        cos_table[89] = 78;
        cos_table[90] = 77;
        cos_table[91] = 75;
        cos_table[92] = 74;
        cos_table[93] = 73;
        cos_table[94] = 72;
        cos_table[95] = 71;
        cos_table[96] = 69;
        cos_table[97] = 68;
        cos_table[98] = 67;
        cos_table[99] = 66;
        cos_table[100] = 64; // +50 deg
    end


    always @(posedge clk or posedge reset) begin
        if(reset) begin
            dT      <= 0;
            phase   <= 0;
            pf_x100 <= 0;
            done    <= 0;
        end

        else if(enable) begin
            // cycle 1: compute dT & raw phase
            dT    <= peak_v - peak_i;
            phase <= ((peak_v - peak_i) * 36) / 100;

            done <= 0;
        end

        else begin
            // cycle 2: wrap & lookup
            // wrap
            if(phase > 180)
                phase <= phase - 180;
            else if(phase < -180)
                phase <= phase + 180;

            // lookup
            if(phase > 50 || phase < -50)
                pf_x100 <= 0;
            else
                pf_x100 <= cos_table[phase + 50];

            done <= 1;
        end
    end

endmodule
