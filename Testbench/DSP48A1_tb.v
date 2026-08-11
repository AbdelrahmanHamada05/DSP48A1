module DSP48A1_tb();
reg [17:0] A, B, D, BCIN;
reg [47:0] C, PCIN;
reg [7:0] OPMODE;
reg CLK, CARRYIN;
reg RSTA, RSTB, RSTC, RSTD, RSTM, RSTP, RSTCARRYIN, RSTOPMODE;
reg CEA, CEB, CEC, CED, CEM, CEP, CECARRYIN, CEOPMODE;
wire [17:0] BCOUT;
wire [47:0] P, PCOUT;
wire [35:0] M;
wire CARRYOUT, CARRYOUTF;
reg [47:0] p_past;
DSP48A1 #(
.A0REG(0),
.A1REG(1),
.B0REG(0),
.B1REG(1),
.CREG(1),
.DREG(1),
.MREG(1),
.PREG(1),
.CARRYINREG(1),
.CARRYOUTREG(1),
.OPMODEREG(1),
.CARRYINSEL("OPMODE5"),
.B_INPUT("DIRECT"),
.RSTTYPE("SYNC")
)dut (
.A(A), .B(B), .D(D), .BCIN(BCIN), .C(C), .PCIN(PCIN), .OPMODE(OPMODE),
.CLK(CLK), .CARRYIN(CARRYIN),
.RSTA(RSTA), .RSTB(RSTB), .RSTC(RSTC), .RSTD(RSTD), .RSTM(RSTM),
.RSTP(RSTP), .RSTCARRYIN(RSTCARRYIN), .RSTOPMODE(RSTOPMODE),
.CEA(CEA), .CEB(CEB), .CEC(CEC), .CED(CED), .CEM(CEM),
.CEP(CEP), .CECARRYIN(CECARRYIN), .CEOPMODE(CEOPMODE),
.BCOUT(BCOUT), .P(P), .PCOUT(PCOUT), .M(M),
.CARRYOUT(CARRYOUT), .CARRYOUTF(CARRYOUTF)
);
initial begin

CLK = 0;
forever #5 CLK = ~CLK;
end
initial begin
    RSTA = 1;
    RSTB = 1;
    RSTC = 1;
    RSTD = 1;
    RSTM = 1;
    RSTP = 1;
    RSTCARRYIN = 1;
    RSTOPMODE = 1;
    A = $random;
    B = $random;
    C = {$random, $random};
    D = $random;
    BCIN = $random;
    PCIN = {$random, $random};
    OPMODE = $random;
    CARRYIN = $random;

    @(negedge CLK);

    if (BCOUT == 0 && P == 0 && PCOUT == 0 && M == 0 && CARRYOUT == 0 && CARRYOUTF == 0)
        $display("SUCCESS: 2.1 Reset Operation Passed!");
    else
        $display("ERROR: 2.1 Reset Operation Failed! BCOUT=%h, P=%h, M=%h", BCOUT, P, M);

    RSTA=0; RSTB=0; RSTC=0; RSTD=0; RSTM=0; RSTP=0; RSTCARRYIN=0; RSTOPMODE=0;
    CEA=1; CEB=1; CEC=1; CED=1; CEM=1; CEP=1; CECARRYIN=1; CEOPMODE=1;
    OPMODE = 8'b11011101;
    A = 20;
    B = 10;
    C = 350;
    D = 25;
    BCIN = $random;
    PCIN = {$random, $random};
    CARRYIN = $random;

    repeat(4) @(negedge CLK);

    if (BCOUT == 18'hf && M == 36'h12c && P == 48'h32 && PCOUT == 48'h32 && CARRYOUT == 1'b0 && CARRYOUTF == 1'b0) begin
        $display("SUCCESS: 2.2 DSP Path 1 Passed!");
    end else begin
        $display("ERROR: 2.2 DSP Path 1 Failed!");
    end

    OPMODE = 8'b00010000;
    A = 20;
    B = 10;
    C = 350;
    D = 25;
    BCIN = $random;
    PCIN = {$random, $random};
    CARRYIN = $random;
    
    repeat(3) @(negedge CLK);

    if (BCOUT == 18'h23 && M == 36'h2bc && P == 48'h0 && PCOUT == 48'h0 && CARRYOUT == 1'b0 && CARRYOUTF == 1'b0) begin
        $display("SUCCESS: 2.3 DSP Path 2 Passed!");
    end else begin
        $display("ERROR: 2.3 DSP Path 2 Failed!");
    end

    OPMODE = 8'b10100111;
    A = 5;
    B = 6;
    C = 350;
    D = 25;
    PCIN = 3000;
    BCIN = $random;
    CARRYIN = $random;

    repeat(3) @(negedge CLK);

    if (BCOUT == 18'h6 && M == 36'h1e && P == 48'hfe6fffec0bb1 && PCOUT == 48'hfe6fffec0bb1 && CARRYOUT == 1'b1 && CARRYOUTF == 1'b1) begin
        $display("SUCCESS: 2.5 DSP Path 4 Passed!");
    end else begin
        $display("ERROR: 2.5 DSP Path 4 Failed!");
    end
    $stop;
end
endmodule