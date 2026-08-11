module DSP48A1 #(
    parameter A0REG = 0,
    parameter A1REG = 1,
    parameter B0REG = 0,
    parameter B1REG = 1,
    parameter CREG = 1,
    parameter DREG = 1,
    parameter MREG = 1,
    parameter PREG = 1,
    parameter CARRYINREG = 1,
    parameter CARRYOUTREG = 1,
    parameter OPMODEREG = 1,
    parameter RSTTYPE = "SYNC",
    parameter B_INPUT = "DIRECT",
    parameter CARRYINSEL = "OPMODE5"
)(
    input [17:0] A, B, D, BCIN,
    input [47:0] C, PCIN,
    input [7:0] OPMODE,
    input CLK, CARRYIN,
    input RSTA, RSTB, RSTC, RSTD, RSTM, RSTP, RSTCARRYIN, RSTOPMODE,
    input CEA, CEB, CEC, CED, CEM, CEP, CECARRYIN, CEOPMODE,
    output [17:0] BCOUT,
    output [47:0] P, PCOUT,
    output [35:0] M,
    output CARRYOUT, CARRYOUTF
);
wire [17:0] bin_mux = (B_INPUT == "DIRECT")? B : (B_INPUT == "CASCADE")? BCIN : 18'b0;
wire carryin_mux = (CARRYINSEL == "CARRYIN")? CARRYIN : (CARRYINSEL == "OPMODE5")? OPMODE[5] : 0;
wire [17:0] a0_out, a1_out, b0_out, b1_out, d_out;
wire [47:0] c_out, p_out;
wire [35:0] m_out;
wire [7:0] opmode_out;

wire carryin_out, cout_out;

dsp_reg #(.WIDTH(18), .RSTTYPE(RSTTYPE), .REG_EN(A0REG)) reg_A0 (
.clk(CLK), .rst(RSTA), .ce(CEA), .d_in(A), .q_out(a0_out)
);

dsp_reg #(.WIDTH(18), .RSTTYPE(RSTTYPE), .REG_EN(A1REG)) reg_A1 (
.clk(CLK), .rst(RSTA), .ce(CEA), .d_in(a0_out), .q_out(a1_out)
);

dsp_reg #(.WIDTH(18), .RSTTYPE(RSTTYPE), .REG_EN(B0REG)) reg_B0 (
.clk(CLK), .rst(RSTB), .ce(CEB), .d_in(bin_mux), .q_out(b0_out)
);

dsp_reg #(.WIDTH(18), .RSTTYPE(RSTTYPE), .REG_EN(DREG)) reg_D (
.clk(CLK), .rst(RSTD), .ce(CED), .d_in(D), .q_out(d_out)
);

dsp_reg #(.WIDTH(48), .RSTTYPE(RSTTYPE), .REG_EN(CREG)) reg_C (
.clk(CLK), .rst(RSTC), .ce(CEC), .d_in(C), .q_out(c_out)
);

dsp_reg #(.WIDTH(1), .RSTTYPE(RSTTYPE), .REG_EN(CARRYINREG)) reg_CYI (
.clk(CLK), .rst(RSTCARRYIN), .ce(CECARRYIN), .d_in(carryin_mux),
.q_out(carryin_out)
);

dsp_reg #(.WIDTH(8), .RSTTYPE(RSTTYPE), .REG_EN(OPMODEREG)) reg_OPMODE (
.clk(CLK), .rst(RSTOPMODE), .ce(CEOPMODE), .d_in(OPMODE), .q_out(opmode_out)
);

wire [17:0] pre_addsub = (opmode_out[6])? (d_out - b0_out) : (d_out + b0_out);

// BUG FIX: OPMODE[4] = 1 selects Pre-Adder, OPMODE[4] = 0 Bypasses
wire [17:0] b1_mux = (opmode_out[4])? pre_addsub : b0_out;
dsp_reg #(.WIDTH(18), .RSTTYPE(RSTTYPE), .REG_EN(B1REG)) reg_B1 (
.clk(CLK), .rst(RSTB), .ce(CEB), .d_in(b1_mux), .q_out(b1_out)
);

wire signed [17:0] signed_a = a1_out;
wire signed [17:0] signed_b = b1_out;
wire [35:0] M_mux = signed_a * signed_b;

dsp_reg #(.WIDTH(36), .RSTTYPE(RSTTYPE), .REG_EN(MREG)) reg_M (
.clk(CLK), .rst(RSTM), .ce(CEM), .d_in(M_mux), .q_out(m_out)
);

reg [47:0] mux_x, mux_z;

always @(*) begin
    case(opmode_out[1:0])
        2'b00: mux_x = 48'b0;
        2'b01: mux_x = { {12{M_mux[35]}}, M_mux }; // Sign extend multiplier
        2'b10: mux_x = p_out;
        2'b11: mux_x = {d_out[11:0], a1_out, b1_out};
    endcase
end
always @(*) begin
    case(opmode_out[3:2])
        2'b00: mux_z = 48'b0;
        2'b01: mux_z = PCIN;
        2'b10: mux_z = p_out;
        2'b11: mux_z = c_out;
    endcase
end
// Safely pad arithmetic variables to 49 bits to prevent Verilog truncation issues
wire [48:0] ext_mux_x = mux_x;
wire [48:0] ext_mux_z = mux_z;
wire [48:0] post_addsub = (opmode_out[7]) ? (ext_mux_z - (ext_mux_x + carryin_out)) : (ext_mux_z + ext_mux_x + carryin_out);
wire [47:0] post_addsub_out = post_addsub[47:0];
wire post_addsub_cout = post_addsub[48];

dsp_reg #(.WIDTH(48), .RSTTYPE(RSTTYPE), .REG_EN(PREG)) reg_P (
.clk(CLK), .rst(RSTP), .ce(CEP), .d_in(post_addsub_out), .q_out(p_out)
);

dsp_reg #(.WIDTH(1), .RSTTYPE(RSTTYPE), .REG_EN(CARRYOUTREG)) reg_CARRYOUT (
.clk(CLK), .rst(RSTP), .ce(CEP), .d_in(post_addsub_cout), .q_out(cout_out)
);

assign P = p_out;
assign PCOUT = p_out;
assign M = m_out;
assign BCOUT = b1_out;

assign CARRYOUT = cout_out;
assign CARRYOUTF = cout_out;
endmodule