@echo off
for /f "delims=" %%P in ('where klayout_app.exe 2^>nul') do set KL=%%P
if "%KL%"=="" set KL=%APPDATA%\KLayout\klayout_app.exe
if not exist "%KL%" set KL=C:\Users\asus\AppData\Roaming\KLayout\klayout_app.exe
start "" "%KL%" "%~dp0asic\runs\tlc_sky130\final\gds\tlc_core.gds"
