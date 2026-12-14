// pwm_gen.sv - generator PWM generik
// Counter maju satu setiap en=1, kembali ke 0 setelah period-1.
// pwm_o = 1 selama cnt < duty (duty >= period -> selalu menyala).
module pwm_gen #(
  parameter int W = 16
) (
  input  logic         clk,
  input  logic         rst_n,
  input  logic         en,
  input  logic [W-1:0] period,
  input  logic [W-1:0] duty,
  output logic         pwm_o
);
  logic [W-1:0] cnt;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      cnt <= '0;
    else if (en)
      cnt <= (cnt == period - 1'b1) ? '0 : cnt + 1'b1;
  end

  assign pwm_o = (cnt < duty);
endmodule
