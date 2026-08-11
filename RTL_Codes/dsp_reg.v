module dsp_reg #(
    parameter WIDTH = 18,
    parameter RSTTYPE = "SYNC",
    parameter REG_EN = 1
)(
    input clk,
    input rst,
    input ce,
    input [WIDTH-1:0] d_in,
    output [WIDTH-1:0] q_out
);

reg [WIDTH-1:0] out_reg;

generate
    if(RSTTYPE == "SYNC") begin
        always @(posedge clk) begin
        if(rst)
            out_reg <= 0;
        else if(ce)
            out_reg <= d_in;
        end
    end
    else if(RSTTYPE == "ASYNC") begin
        always @(posedge clk or posedge rst) begin
            if(rst)
                out_reg <= 0;
            else if(ce)
                out_reg <= d_in;
        end
    end
endgenerate

assign q_out = (REG_EN)? out_reg : d_in;

endmodule