// tb_de10lite_top.sv - uji asap wrapper DE10-Lite (parameter dipercepat)
`timescale 1ns/1ps
module tb_de10lite_top;
  logic clk = 0; logic [1:0] KEY = 2'b11; logic [9:0] SW = '0;
  logic [9:0] LEDR; logic [7:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
  int errors = 0;
  always #10 clk = ~clk;
  tlc_de10lite_top #(.TICK_DIV(4), .T_GREEN(10), .T_YELLOW(3), .T_ALLRED(2),
    .T_EMG_MIN(6), .PWM_PERIOD(8), .DUTY_DAY(8), .DUTY_NIGHT(3), .BLINK_PERIOD(4))
    dut (.MAX10_CLK1_50(clk), .KEY, .SW, .LEDR, .HEX0, .HEX1, .HEX2, .HEX3, .HEX4, .HEX5);
  task automatic expect_(string what, bit ok);
    if (!ok) begin errors++; $display("FAIL: %s (LEDR=%b HEX0=%b HEX1=%b)", what, LEDR, HEX0, HEX1); end
    else $display("ok  : %s", what);
  endtask
  initial begin
    repeat (5) @(posedge clk);
    expect_("reset: semua merah, HEX0 = 5", LEDR == 10'b100_0000_100 && HEX0 == 8'b1001_0010);
    SW[9] = 1;                                   // RUN
    repeat (20) @(posedge clk); #1;
    expect_("siklus normal: U-S hijau, HEX0 = 0", LEDR[9:7] == 3'b001 && LEDR[2:0] == 3'b100 && HEX0 == 8'b1100_0000);
    KEY[1] = 0;                                  // tekan tombol ambulans T-B
    repeat (60) @(posedge clk); #1;
    expect_("darurat T-B: T-B hijau, HEX0 = 7, HEX1 = E", LEDR[2:0] == 3'b001 && LEDR[9] && HEX0 == 8'b1111_1000 && HEX1 == 8'b1000_0110);
    KEY[1] = 1;
    repeat (200) @(posedge clk); #1;
    expect_("kembali normal, HEX1 mati", HEX1 == 8'hFF);
    expect_("HEX2..5 mati", HEX2 == 8'hFF && HEX3 == 8'hFF && HEX4 == 8'hFF && HEX5 == 8'hFF);
    if (errors == 0) $display("PASS"); else $display("FAIL");
    $finish;
  end
endmodule
