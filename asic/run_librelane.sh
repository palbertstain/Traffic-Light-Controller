#!/usr/bin/env bash
# Jalankan flow RTL-to-GDSII tlc_core dengan LibreLane (Sky130, 50 MHz).
# Prasyarat: Python 3.10+ dan Docker (di Windows: WSL2 + Docker Desktop).
# Pemakaian (dari folder tugas-besar/asic):  bash run_librelane.sh
set -euo pipefail
cd "$(dirname "$0")"
if [ ! -d .venv ]; then
  python3 -m venv .venv
  .venv/bin/pip install --upgrade pip
  .venv/bin/pip install librelane
fi
# Mount folder tugas-besar agar ../rtl terlihat dari dalam container
.venv/bin/librelane --dockerized --docker-mount "$(cd .. && pwd)" -- \
  --pdk sky130A --run-tag tlc_sky130 --overwrite config.json
echo
echo "Flow selesai. Ringkasan metrik:"
.venv/bin/python analyze_run.py runs/tlc_sky130
echo
echo "Buka layout:  klayout runs/tlc_sky130/final/gds/tlc_core.gds"
