// tlc_pkg.sv - definisi state FSM tlc_core
package tlc_pkg;
  typedef enum logic [2:0] {
    NS_G   = 3'd0,  // U-S hijau,  T-B merah
    NS_Y   = 3'd1,  // U-S kuning, T-B merah
    AR_NS  = 3'd2,  // semua merah setelah U-S
    EW_G   = 3'd3,  // U-S merah,  T-B hijau
    EW_Y   = 3'd4,  // U-S merah,  T-B kuning
    AR_EW  = 3'd5,  // semua merah setelah T-B (state reset)
    EMG_NS = 3'd6,  // darurat: U-S hijau, T-B merah + kuning kedip
    EMG_EW = 3'd7   // darurat: T-B hijau, U-S merah + kuning kedip
  } state_t;
endpackage
