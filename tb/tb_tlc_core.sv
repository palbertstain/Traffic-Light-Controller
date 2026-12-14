// tb_tlc_core.sv - testbench self-checking untuk tlc_core
// Membandingkan DUT dengan golden model (vectors.hex) siklus per siklus.
// Format vektor 16 bit: [15:12] {rst_n, emg_ns, emg_ew, night}
//                       [9:4]   {ns_r, ns_y, ns_g, ew_r, ew_y, ew_g}
//                       [2:0]   state
`timescale 1ns/1ps
module tb_tlc_core;
  localparam int MAXV = 20000;

  logic clk = 1'b0, rst_n = 1'b0, emg_ns = 1'b0, emg_ew = 1'b0, night = 1'b0;
  logic ns_r, ns_y, ns_g, ew_r, ew_y, ew_g;
  logic [2:0] state_o;

  always #10 clk = ~clk; // 50 MHz

  tlc_core #(
    .TICK_DIV(4), .T_GREEN(10), .T_YELLOW(3), .T_ALLRED(2), .T_EMG_MIN(6),
    .PWM_PERIOD(8), .DUTY_DAY(8), .DUTY_NIGHT(3), .BLINK_PERIOD(4)
  ) dut (
    .clk, .rst_n, .emg_ns, .emg_ew, .night_mode(night),
    .ns_r, .ns_y, .ns_g, .ew_r, .ew_y, .ew_g, .state_o
  );

  logic [15:0] vec [0:MAXV-1];
  int n, errors, i, j;
  bit seen_state [8];
  bit seen_arc   [8][8];
  logic [2:0] prev_state;
  string vecfile;

  initial begin
    if (!$value$plusargs("VEC=%s", vecfile)) vecfile = "vectors.hex";
    for (i = 0; i < MAXV; i++) vec[i] = 'x;
    $readmemh(vecfile, vec);
    n = 0;
    while (n < MAXV && !$isunknown(vec[n])) n++;
    if (n == 0) begin
      $display("FAIL: tidak ada vektor di %s", vecfile);
      $finish;
    end
    $dumpfile("tb_tlc_core.vcd");
    $dumpvars(0, tb_tlc_core);

    errors = 0;
    prev_state = state_o;
    for (i = 0; i < n; i++) begin
      @(negedge clk);
      {rst_n, emg_ns, emg_ew, night} = vec[i][15:12];
      prev_state = state_o;
      @(posedge clk); #1;
      if ({ns_r, ns_y, ns_g, ew_r, ew_y, ew_g} !== vec[i][9:4] ||
          state_o !== vec[i][2:0]) begin
        errors++;
        if (errors <= 10)
          $display("MISMATCH siklus %0d: dapat lampu=%b state=%0d, harap lampu=%b state=%0d",
                   i, {ns_r, ns_y, ns_g, ew_r, ew_y, ew_g}, state_o,
                   vec[i][9:4], vec[i][2:0]);
      end
      // Pemeriksaan keselamatan: dua arah tidak boleh hijau bersamaan
      if (ns_g && ew_g) begin
        errors++;
        $display("BAHAYA siklus %0d: U-S dan T-B hijau bersamaan", i);
      end
      // Cakupan
      if (rst_n) begin
        seen_state[state_o] = 1'b1;
        if (state_o != prev_state) seen_arc[prev_state][state_o] = 1'b1;
      end
    end

    begin : coverage
      int ns_cnt, arc_cnt;
      ns_cnt = 0; arc_cnt = 0;
      for (i = 0; i < 8; i++) begin
        if (seen_state[i]) ns_cnt++;
        for (j = 0; j < 8; j++) if (seen_arc[i][j]) arc_cnt++;
      end
      $display("Cakupan: %0d/8 state, %0d/14 transisi", ns_cnt, arc_cnt);
    end
    $display("Vektor diuji: %0d, mismatch: %0d", n, errors);
    if (errors == 0) $display("PASS");
    else             $display("FAIL");
    $finish;
  end
endmodule
