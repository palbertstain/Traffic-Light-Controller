// tlc_de10lite_top.sv - wrapper FPGA untuk Terasic DE10-Lite (MAX 10)
// Semua hal khusus board ada di sini; tlc_core tidak diubah sama sekali.
//
//   MAX10_CLK1_50 : clock 50 MHz (tanpa PLL, langsung ke core)
//   SW[9]         : RUN (0 = reset, 1 = jalan)
//   SW[0]         : mode malam (lampu redup)
//   KEY[0]/SW[1]  : ambulans dari U-S (tombol = sesaat, switch = ditahan)
//   KEY[1]/SW[2]  : ambulans dari T-B
//   LEDR[9:7]     : U-S merah, kuning, hijau
//   LEDR[2:0]     : T-B merah, kuning, hijau
//   HEX0          : nomor state FSM (0..7)
//   HEX1          : "E" saat mode darurat
module tlc_de10lite_top #(
  parameter int TICK_DIV     = 5_000_000,
  parameter int T_GREEN      = 100,
  parameter int T_YELLOW     = 30,
  parameter int T_ALLRED     = 20,
  parameter int T_EMG_MIN    = 50,
  parameter int PWM_PERIOD   = 50_000,
  parameter int DUTY_DAY     = 50_000,
  parameter int DUTY_NIGHT   = 15_000,
  parameter int BLINK_PERIOD = 10
) (
  input  logic       MAX10_CLK1_50,
  input  logic [1:0] KEY,    // aktif-rendah
  /* verilator lint_off UNUSEDSIGNAL */  // SW[8:3] sengaja tidak dipakai
  input  logic [9:0] SW,
  /* verilator lint_on UNUSEDSIGNAL */
  output logic [9:0] LEDR,
  output logic [7:0] HEX0,   // aktif-rendah, {dp, g, f, e, d, c, b, a}
  output logic [7:0] HEX1,
  output logic [7:0] HEX2,
  output logic [7:0] HEX3,
  output logic [7:0] HEX4,
  output logic [7:0] HEX5
);
  logic clk;
  assign clk = MAX10_CLK1_50;

  // Reset: asserted asinkron, dilepas sinkron dengan clk
  logic [1:0] rst_sync;
  logic       rst_n;
  always_ff @(posedge clk or negedge SW[9]) begin
    if (!SW[9]) rst_sync <= 2'b00;
    else        rst_sync <= {rst_sync[0], 1'b1};
  end
  assign rst_n = rst_sync[1];

  logic ns_r, ns_y, ns_g, ew_r, ew_y, ew_g;
  logic [2:0] state;

  tlc_core #(
    .TICK_DIV(TICK_DIV), .T_GREEN(T_GREEN), .T_YELLOW(T_YELLOW),
    .T_ALLRED(T_ALLRED), .T_EMG_MIN(T_EMG_MIN), .PWM_PERIOD(PWM_PERIOD),
    .DUTY_DAY(DUTY_DAY), .DUTY_NIGHT(DUTY_NIGHT), .BLINK_PERIOD(BLINK_PERIOD)
  ) u_core (
    .clk       (clk),
    .rst_n     (rst_n),
    .emg_ns    (~KEY[0] | SW[1]),
    .emg_ew    (~KEY[1] | SW[2]),
    .night_mode(SW[0]),
    .ns_r(ns_r), .ns_y(ns_y), .ns_g(ns_g),
    .ew_r(ew_r), .ew_y(ew_y), .ew_g(ew_g),
    .state_o   (state)
  );

  assign LEDR = {ns_r, ns_y, ns_g, 4'b0000, ew_r, ew_y, ew_g};

  // 7-segment aktif-rendah, titik (dp) mati
  always_comb begin
    case (state)
      3'd0: HEX0 = 8'b1100_0000; // 0
      3'd1: HEX0 = 8'b1111_1001; // 1
      3'd2: HEX0 = 8'b1010_0100; // 2
      3'd3: HEX0 = 8'b1011_0000; // 3
      3'd4: HEX0 = 8'b1001_1001; // 4
      3'd5: HEX0 = 8'b1001_0010; // 5
      3'd6: HEX0 = 8'b1000_0010; // 6
      3'd7: HEX0 = 8'b1111_1000; // 7
      default: HEX0 = 8'hFF;
    endcase
  end
  assign HEX1 = state[2] & state[1] ? 8'b1000_0110 : 8'hFF; // "E" di state 6/7
  assign HEX2 = 8'hFF;
  assign HEX3 = 8'hFF;
  assign HEX4 = 8'hFF;
  assign HEX5 = 8'hFF;
endmodule
