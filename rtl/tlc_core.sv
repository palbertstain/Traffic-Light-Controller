// tlc_core.sv - pengendali lampu lalu lintas dengan prioritas ambulans
// Core portabel: tanpa PLL, primitif vendor, atau pemetaan pin.
// Nilai default parameter = nilai FPGA/ASIC pada clk 50 MHz (tick 0,1 s).
module tlc_core #(
  parameter int TICK_DIV     = 5_000_000, // siklus clk per tick
  parameter int T_GREEN      = 100,       // tick
  parameter int T_YELLOW     = 30,        // tick
  parameter int T_ALLRED     = 20,        // tick
  parameter int T_EMG_MIN    = 50,        // tick
  parameter int PWM_PERIOD   = 50_000,    // siklus clk (1 kHz)
  parameter int DUTY_DAY     = 50_000,    // 100 %
  parameter int DUTY_NIGHT   = 15_000,    // 30 %
  parameter int BLINK_PERIOD = 10,        // tick (1 Hz)
  parameter int TIMER_W      = 8,
  parameter int PWM_W        = 16
) (
  input  logic       clk,
  input  logic       rst_n,       // reset asinkron aktif-rendah
  input  logic       emg_ns,      // sensor ambulans arah U-S
  input  logic       emg_ew,      // sensor ambulans arah T-B
  input  logic       night_mode,  // 1 = malam (lampu redup)
  output logic       ns_r, ns_y, ns_g,
  output logic       ew_r, ew_y, ew_g,
  output logic [2:0] state_o
);
  localparam int PRESC_W = (TICK_DIV > 1) ? $clog2(TICK_DIV) : 1;
  localparam logic [TIMER_W-1:0] TIMER_MAX = '1;

  // ---------------- Sinkronisasi input ----------------
  logic emg_ns_s, emg_ew_s, night_s;
  sync_2ff u_sync_ns    (.clk(clk), .rst_n(rst_n), .d(emg_ns),     .q(emg_ns_s));
  sync_2ff u_sync_ew    (.clk(clk), .rst_n(rst_n), .d(emg_ew),     .q(emg_ew_s));
  sync_2ff u_sync_night (.clk(clk), .rst_n(rst_n), .d(night_mode), .q(night_s));

  // ---------------- Prescaler -> tick ----------------
  logic [PRESC_W-1:0] presc;
  logic               tick;
  assign tick = (presc == PRESC_W'(TICK_DIV - 1));

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)    presc <= '0;
    else if (tick) presc <= '0;
    else           presc <= presc + 1'b1;
  end

  // ---------------- FSM + timer ----------------
  tlc_pkg::state_t             state, state_nxt;
  logic [TIMER_W-1:0] timer;

  logic t_green, t_yellow, t_allred, t_emg;
  assign t_green  = (timer >= TIMER_W'(T_GREEN));
  assign t_yellow = (timer >= TIMER_W'(T_YELLOW));
  assign t_allred = (timer >= TIMER_W'(T_ALLRED));
  assign t_emg    = (timer >= TIMER_W'(T_EMG_MIN));

  always_comb begin
    state_nxt = state;
    unique case (state)
      tlc_pkg::NS_G:   if (emg_ns_s)                    state_nxt = tlc_pkg::EMG_NS;
              else if (emg_ew_s || t_green)    state_nxt = tlc_pkg::NS_Y;
      tlc_pkg::NS_Y:   if (t_yellow)                    state_nxt = tlc_pkg::AR_NS;
      tlc_pkg::AR_NS:  if (t_allred) begin
                if      (emg_ns_s)             state_nxt = tlc_pkg::EMG_NS;
                else if (emg_ew_s)             state_nxt = tlc_pkg::EMG_EW;
                else                           state_nxt = tlc_pkg::EW_G;
              end
      tlc_pkg::EW_G:   if (emg_ew_s)                    state_nxt = tlc_pkg::EMG_EW;
              else if (emg_ns_s || t_green)    state_nxt = tlc_pkg::EW_Y;
      tlc_pkg::EW_Y:   if (t_yellow)                    state_nxt = tlc_pkg::AR_EW;
      tlc_pkg::AR_EW:  if (t_allred) begin
                if      (emg_ns_s)             state_nxt = tlc_pkg::EMG_NS;
                else if (emg_ew_s)             state_nxt = tlc_pkg::EMG_EW;
                else                           state_nxt = tlc_pkg::NS_G;
              end
      tlc_pkg::EMG_NS: if (t_emg && !emg_ns_s)          state_nxt = tlc_pkg::NS_Y;
      tlc_pkg::EMG_EW: if (t_emg && !emg_ew_s)          state_nxt = tlc_pkg::EW_Y;
      default:                                 state_nxt = tlc_pkg::AR_EW;
    endcase
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= tlc_pkg::AR_EW;
      timer <= '0;
    end else begin
      state <= state_nxt;
      if (state_nxt != state)              timer <= '0;
      else if (tick && timer != TIMER_MAX) timer <= timer + 1'b1;
    end
  end

  // ---------------- PWM: peredupan dan kedip ----------------
  logic dim, blink;

  pwm_gen #(.W(PWM_W)) u_dim (
    .clk(clk), .rst_n(rst_n),
    .en    (1'b1),
    .period(PWM_W'(PWM_PERIOD)),
    .duty  (night_s ? PWM_W'(DUTY_NIGHT) : PWM_W'(DUTY_DAY)),
    .pwm_o (dim)
  );

  pwm_gen #(.W(PWM_W)) u_blink (
    .clk(clk), .rst_n(rst_n),
    .en    (tick),
    .period(PWM_W'(BLINK_PERIOD)),
    .duty  (PWM_W'(BLINK_PERIOD / 2)),
    .pwm_o (blink)
  );

  // ---------------- Output logic ----------------
  logic [5:0] lamp_raw; // {ns_r, ns_y, ns_g, ew_r, ew_y, ew_g}
  always_comb begin
    unique case (state)
      tlc_pkg::NS_G:    lamp_raw = 6'b001_100;
      tlc_pkg::NS_Y:    lamp_raw = 6'b010_100;
      tlc_pkg::AR_NS:   lamp_raw = 6'b100_100;
      tlc_pkg::EW_G:    lamp_raw = 6'b100_001;
      tlc_pkg::EW_Y:    lamp_raw = 6'b100_010;
      tlc_pkg::AR_EW:   lamp_raw = 6'b100_100;
      tlc_pkg::EMG_NS:  lamp_raw = {3'b001, 1'b1, blink, 1'b0};
      tlc_pkg::EMG_EW:  lamp_raw = {1'b1, blink, 1'b0, 3'b001};
      default: lamp_raw = 6'b100_100;
    endcase
  end

  assign {ns_r, ns_y, ns_g, ew_r, ew_y, ew_g} = lamp_raw & {6{dim}};
  assign state_o = state;
endmodule
