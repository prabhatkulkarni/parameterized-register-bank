module parameterized_register_bank #(
    parameter DATA_WIDTH = 8,
    parameter DEPTH = 8,
    parameter ADDRESS_WIDTH = (DEPTH == 1) ? 1 : $clog2(DEPTH)
)(
    input clk, wr_en, rst,

    input [DATA_WIDTH-1:0] wr_data,
    input [ADDRESS_WIDTH-1:0] wr_address,
    input [ADDRESS_WIDTH-1:0] rd_address,

    output reg [DATA_WIDTH-1:0] rd_data,
    output reg rd_valid
);

    reg [DATA_WIDTH-1:0] memory [0:DEPTH-1];

    always @(posedge clk) begin
        if (rst) begin
            rd_data  <= 0;
            rd_valid <= 1'b0;
        end
        else begin

            if (wr_en && (wr_address < DEPTH))
                memory[wr_address] <= wr_data;

            if (rd_address < DEPTH) begin
                rd_data  <= memory[rd_address];
                rd_valid <= 1'b1;
            end
            else begin
                rd_data  <= 0;
                rd_valid <= 1'b0;
            end

        end
    end

endmodule