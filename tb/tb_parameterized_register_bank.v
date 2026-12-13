`timescale 1ns/1ps

module tb_parameterizer_register_bank;

reg clk, rst, wr_en;
reg [7:0] wr_data;
reg [2:0] wr_address, rd_address;

wire [7:0] rd_data;
wire rd_valid;

parameterized_register_bank #(
    .DATA_WIDTH(8),
    .DEPTH(6),
    .ADDRESS_WIDTH(3)
) dut (
    .clk(clk),
    .rst(rst),
    .wr_en(wr_en),
    .wr_data(wr_data),
    .wr_address(wr_address),
    .rd_address(rd_address),
    .rd_data(rd_data),
    .rd_valid(rd_valid)
);

always #5 clk = ~clk;

// Apply inputs before the rising edge
task apply_cycle;
    input reset_i;
    input write_enable_i;
    input [7:0] write_data_i;
    input [2:0] write_address_i;
    input [2:0] read_address_i;
    begin
        @(negedge clk);
        rst = reset_i;
        wr_en = write_enable_i;
        wr_data = write_data_i;
        wr_address = write_address_i;
        rd_address = read_address_i;

        @(posedge clk);
        #1;
    end
endtask

// Check both output signals
task check_outputs;
    input [7:0] expected_data;
    input expected_valid;
    begin
        if (rd_data !== expected_data ||
            rd_valid !== expected_valid)
            $fatal(1,
                "FAIL: expected data=%0d valid=%b, got data=%0d valid=%b",
                expected_data, expected_valid, rd_data, rd_valid);
        else
            $display("PASS: data=%0d valid=%b",
                     rd_data, rd_valid);
    end
endtask

initial begin
    clk = 0;
    rst = 0;
    wr_en = 0;
    wr_data = 0;
    wr_address = 0;
    rd_address = 0;

    // 1. Reset
    apply_cycle(1, 0, 0, 0, 0);
    check_outputs(0, 0);

    // 2. Write 40 to address 3
    apply_cycle(0, 1, 40, 3, 7);
    check_outputs(0, 0);

    // 3. Same-address read/write:
    //    Old value must be observed
    apply_cycle(0, 1, 99, 3, 3);
    check_outputs(40, 1);

    // 4. New value must be visible next cycle
    apply_cycle(0, 0, 0, 0, 3);
    check_outputs(99, 1);

    // 5. Invalid write must not corrupt valid data
    apply_cycle(0, 1, 123, 6, 3);
    check_outputs(99, 1);

    // 6. Invalid read
    apply_cycle(0, 0, 0, 0, 6);
    check_outputs(0, 0);

    // 7. Test the last valid address
    apply_cycle(0, 1, 60, 5, 7);
    check_outputs(0, 0);

    apply_cycle(0, 0, 0, 0, 5);
    check_outputs(60, 1);

    // 8. Reset must not clear memory
    //    Write during reset must be ignored
    apply_cycle(1, 1, 111, 3, 3);
    check_outputs(0, 0);

    apply_cycle(0, 0, 0, 0, 3);
    check_outputs(99, 1);

    $display("--------------------------------");
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
