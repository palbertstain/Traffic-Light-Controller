@echo off
REM run_sim.bat - jalankan kedua simulasi dengan Icarus Verilog (Windows)
REM Klik dua kali file ini, atau jalankan dari Command Prompt di folder tugas-besar.
cd /d "%~dp0"
if not exist sim mkdir sim

echo ===== [1/2] Testbench core: tb_tlc_core =====
iverilog -g2012 -o sim\tb.vvp rtl\tlc_pkg.sv rtl\sync_2ff.sv rtl\pwm_gen.sv rtl\tlc_core.sv tb\tb_tlc_core.sv
if errorlevel 1 goto gagal
pushd sim
vvp -n tb.vvp +VEC=../golden_model/vectors.hex
popd

echo.
echo ===== [2/2] Testbench wrapper DE10-Lite: tb_de10lite_top =====
iverilog -g2012 -o sim\tb_top.vvp rtl\tlc_pkg.sv rtl\sync_2ff.sv rtl\pwm_gen.sv rtl\tlc_core.sv fpga\de10lite\tlc_de10lite_top.sv tb\tb_de10lite_top.sv
if errorlevel 1 goto gagal
vvp -n sim\tb_top.vvp

echo.
echo Selesai. Waveform: gtkwave sim\tb_tlc_core.vcd
pause
exit /b 0

:gagal
echo Kompilasi GAGAL. Cek pesan error di atas.
pause
exit /b 1
 