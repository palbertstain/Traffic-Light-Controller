#!/usr/bin/env python3
"""Ringkas hasil LibreLane untuk laporan (Yosys, OpenSTA, OpenROAD, signoff).

Pemakaian:  python3 analyze_run.py runs/tlc_sky130  [> ringkasan.md]
Membaca final/metrics.json lalu mencetak tabel Markdown siap tempel.
"""
import json
import pathlib
import sys

ROWS = [
    ("Yosys", "Jumlah sel standar", "design__instance__count__stdcell", ""),
    ("Yosys", "Jumlah instance total", "design__instance__count", ""),
    ("Yosys", "Luas sel", "design__instance__area", "um^2"),
    ("OpenSTA", "Setup worst slack", "timing__setup__ws", "ns"),
    ("OpenSTA", "Hold worst slack", "timing__hold__ws", "ns"),
    ("OpenSTA", "Pelanggaran setup", "timing__setup_vio__count", ""),
    ("OpenSTA", "Pelanggaran hold", "timing__hold_vio__count", ""),
    ("OpenROAD", "Daya total", "power__total", "W"),
    ("OpenROAD", "Daya internal", "power__internal__total", "W"),
    ("OpenROAD", "Daya switching", "power__switching__total", "W"),
    ("OpenROAD", "Daya leakage", "power__leakage__total", "W"),
    ("OpenROAD", "Die bbox", "design__die__bbox", "um"),
    ("OpenROAD", "Core bbox", "design__core__bbox", "um"),
    ("OpenROAD", "Utilisasi core", "design__instance__utilization", ""),
    ("OpenROAD", "Panjang kabel", "route__wirelength", "um"),
    ("Signoff", "DRC Magic", "magic__drc_error__count", ""),
    ("Signoff", "DRC KLayout", "klayout__drc_error__count", ""),
    ("Signoff", "Error LVS", "design__lvs_error__count", ""),
    ("Signoff", "Antenna (net melanggar)", "antenna__violating__nets__count", ""),
]


def main():
    run = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "runs/tlc_sky130")
    mfile = run / "final" / "metrics.json"
    if not mfile.exists():
        sys.exit(f"Tidak ada {mfile}. Apakah flow sudah selesai?")
    m = json.loads(mfile.read_text())

    print(f"| Tool | Metrik | Nilai | Satuan |\n| --- | --- | --- | --- |")
    for tool, label, key, unit in ROWS:
        val = m.get(key)
        if val is None:  # beberapa metrik punya akhiran corner
            hits = [k for k in m if k.startswith(key + "__corner")]
            val = m[hits[0]] if hits else "tidak ada"
        print(f"| {tool} | {label} | {val} | {unit} |")

    period = 20.0
    ws = m.get("timing__setup__ws")
    if isinstance(ws, (int, float)):
        print(f"\nFmax perkiraan = 1 / ({period} - {ws:.3f}) ns = "
              f"{1000.0 / (period - ws):.1f} MHz")
    ok = all(m.get(k, 1) == 0 for k in (
        "magic__drc_error__count", "design__lvs_error__count",
        "timing__setup_vio__count", "timing__hold_vio__count"))
    print("\nChecklist minimum (DRC 0, LVS bersih, timing terpenuhi):",
          "LULUS" if ok else "BELUM, periksa metrik di atas")
    sta = sorted(run.glob("*stapostpnr*"))
    if sta:
        print(f"Laporan jalur kritis: {sta[-1]}/ (cari file max.rpt / summary.rpt)")


if __name__ == "__main__":
    main()
