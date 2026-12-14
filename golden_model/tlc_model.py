#!/usr/bin/env python3
"""Golden model tlc_core (lampu lalu lintas + prioritas ambulans + PWM).

Model ini cycle-accurate: satu langkah = satu tepi naik clk. Ia menghasilkan
file vektor uji untuk testbench SystemVerilog ($readmemh) dan laporan cakupan
state/transisi FSM.

Pemakaian:
    python3 tlc_model.py            # tulis vectors.hex + vectors_readable.txt
    python3 tlc_model.py --seed 7 --random 4000
"""
import argparse
import random

# ---------------- Parameter (nilai untuk simulasi; FPGA/ASIC memakai nilai lain) ----
P = dict(
    TICK_DIV=4,       # siklus clk per tick (FPGA 50 MHz: 5_000_000 -> 0,1 s)
    T_GREEN=10,       # tick (FPGA: 100 = 10 s)
    T_YELLOW=3,       # tick (FPGA: 30 = 3 s)
    T_ALLRED=2,       # tick (FPGA: 20 = 2 s)
    T_EMG_MIN=6,      # tick minimum hijau darurat (FPGA: 50 = 5 s)
    PWM_PERIOD=8,     # siklus clk per periode PWM redup (FPGA: 50_000 -> 1 kHz)
    DUTY_DAY=8,       # siklus ON per periode saat siang (100 %)
    DUTY_NIGHT=3,     # siklus ON per periode saat malam (37,5 %)
    BLINK_PERIOD=4,   # tick per periode kedip (FPGA: 10 -> 1 Hz), duty 50 %
    TIMER_W=8,        # lebar timer (saturasi 255)
)

# Encoding state (harus sama dengan enum di RTL)
NS_G, NS_Y, AR_NS, EW_G, EW_Y, AR_EW, EMG_NS, EMG_EW = range(8)
NAMES = ["NS_G", "NS_Y", "AR_NS", "EW_G", "EW_Y", "AR_EW", "EMG_NS", "EMG_EW"]

# Semua transisi yang sah (14 busur) untuk laporan cakupan
ARCS = {
    (NS_G, EMG_NS), (NS_G, NS_Y), (NS_Y, AR_NS),
    (AR_NS, EMG_NS), (AR_NS, EMG_EW), (AR_NS, EW_G),
    (EW_G, EMG_EW), (EW_G, EW_Y), (EW_Y, AR_EW),
    (AR_EW, EMG_NS), (AR_EW, EMG_EW), (AR_EW, NS_G),
    (EMG_NS, NS_Y), (EMG_EW, EW_Y),
}


class TlcModel:
    def __init__(self, p=P):
        self.p = p
        self.reset()

    def reset(self):
        self.sync = {"emg_ns": [0, 0], "emg_ew": [0, 0], "night": [0, 0]}
        self.presc = 0
        self.state = AR_EW
        self.timer = 0
        self.dcnt = 0
        self.bcnt = 0

    # ---- sinyal kombinasional dari register saat ini ----
    def tick(self):
        return self.presc == self.p["TICK_DIV"] - 1

    def next_state(self):
        p, s, t = self.p, self.state, self.timer
        ns = self.sync["emg_ns"][1]
        ew = self.sync["emg_ew"][1]
        if s == NS_G:
            if ns: return EMG_NS
            if ew or t >= p["T_GREEN"]: return NS_Y
        elif s == NS_Y:
            if t >= p["T_YELLOW"]: return AR_NS
        elif s == AR_NS:
            if t >= p["T_ALLRED"]:
                return EMG_NS if ns else EMG_EW if ew else EW_G
        elif s == EW_G:
            if ew: return EMG_EW
            if ns or t >= p["T_GREEN"]: return EW_Y
        elif s == EW_Y:
            if t >= p["T_YELLOW"]: return AR_EW
        elif s == AR_EW:
            if t >= p["T_ALLRED"]:
                return EMG_NS if ns else EMG_EW if ew else NS_G
        elif s == EMG_NS:
            if t >= p["T_EMG_MIN"] and not ns: return NS_Y
        elif s == EMG_EW:
            if t >= p["T_EMG_MIN"] and not ew: return EW_Y
        return s

    def outputs(self):
        """(ns_r, ns_y, ns_g, ew_r, ew_y, ew_g, state) dari register saat ini."""
        p, s = self.p, self.state
        duty = p["DUTY_NIGHT"] if self.sync["night"][1] else p["DUTY_DAY"]
        dim = 1 if self.dcnt < duty else 0
        blink = 1 if self.bcnt < p["BLINK_PERIOD"] // 2 else 0
        raw = {  # ns_r ns_y ns_g ew_r ew_y ew_g
            NS_G:  (0, 0, 1, 1, 0, 0),
            NS_Y:  (0, 1, 0, 1, 0, 0),
            AR_NS: (1, 0, 0, 1, 0, 0),
            EW_G:  (1, 0, 0, 0, 0, 1),
            EW_Y:  (1, 0, 0, 0, 1, 0),
            AR_EW: (1, 0, 0, 1, 0, 0),
            EMG_NS: (0, 0, 1, 1, blink, 0),
            EMG_EW: (1, blink, 0, 0, 0, 1),
        }[s]
        return tuple(b & dim for b in raw) + (s,)

    # ---- satu tepi naik clk ----
    def step(self, rst_n, emg_ns, emg_ew, night):
        if not rst_n:
            self.reset()
            return
        p = self.p
        tick = self.tick()
        nxt = self.next_state()
        # timer
        if nxt != self.state:
            timer = 0
        elif tick and self.timer < (1 << p["TIMER_W"]) - 1:
            timer = self.timer + 1
        else:
            timer = self.timer
        # prescaler, PWM redup, kedip
        presc = 0 if tick else self.presc + 1
        dcnt = 0 if self.dcnt == p["PWM_PERIOD"] - 1 else self.dcnt + 1
        if tick:
            bcnt = 0 if self.bcnt == p["BLINK_PERIOD"] - 1 else self.bcnt + 1
        else:
            bcnt = self.bcnt
        # sinkronisasi 2-FF
        for k, v in (("emg_ns", emg_ns), ("emg_ew", emg_ew), ("night", night)):
            self.sync[k] = [v, self.sync[k][0]]
        self.state, self.timer = nxt, timer
        self.presc, self.dcnt, self.bcnt = presc, dcnt, bcnt


# ---------------- Stimulus ----------------
def stimulus(n_random, seed):
    """Daftar (rst_n, emg_ns, emg_ew, night) per siklus: skenario terarah + acak."""
    v = []
    hold = lambda n, r=1, a=0, b=0, c=0: v.extend([(r, a, b, c)] * n)
    hold(3, r=0)                    # reset
    hold(400)                       # siklus normal penuh, siang
    hold(200, c=1)                  # siklus normal, malam (redup)
    hold(10, a=1); hold(60)         # ambulans U-S
    hold(10, b=1); hold(60)         # ambulans T-B
    hold(40, a=1, b=1); hold(120)   # dua ambulans sekaligus
    hold(150, a=1); hold(80)        # ambulans U-S lama (hijau ditahan)
    rng = random.Random(seed)
    while len(v) < 1300 + n_random:  # acak: pulsa sensor dengan panjang acak
        a = 1 if rng.random() < 0.15 else 0
        b = 1 if rng.random() < 0.15 else 0
        c = 1 if rng.random() < 0.3 else 0
        r = 0 if rng.random() < 0.005 else 1
        hold(rng.randint(1, 60), r=r, a=a, b=b, c=c)
    return v


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--random", type=int, default=6000)
    ap.add_argument("--out", default="vectors.hex")
    args = ap.parse_args()

    m = TlcModel()
    seen_s, seen_a = set(), set()
    lines, readable = [], []
    for cyc, (r, a, b, c) in enumerate(stimulus(args.random, args.seed)):
        # format vektor: input dipakai pada siklus ini, lalu output yang
        # diharapkan SETELAH tepi naik.
        prev = m.state
        m.step(r, a, b, c)
        if r:
            seen_s.add(m.state)
            if m.state != prev:
                seen_a.add((prev, m.state))
        o = m.outputs()
        inp = (r << 3) | (a << 2) | (b << 1) | c
        lamps = 0
        for bit in o[:6]:
            lamps = (lamps << 1) | bit
        word = (inp << 12) | (lamps << 4) | o[6]
        lines.append(f"{word:04x}")
        readable.append(f"{cyc:6d} rst_n={r} emg_ns={a} emg_ew={b} night={c} | "
                        f"NS rgy={o[0]}{o[1]}{o[2]} EW rgy={o[3]}{o[4]}{o[5]} {NAMES[o[6]]}")
    with open(args.out, "w") as f:
        f.write("\n".join(lines) + "\n")
    with open(args.out.replace(".hex", "_readable.txt"), "w") as f:
        f.write("\n".join(readable) + "\n")

    print(f"{len(lines)} vektor ditulis ke {args.out}")
    print(f"State tercakup  : {len(seen_s)}/8  {[NAMES[s] for s in sorted(seen_s)]}")
    bad = seen_a - ARCS
    print(f"Transisi tercakup: {len(seen_a & ARCS)}/{len(ARCS)}")
    for x in sorted(ARCS - seen_a):
        print("  BELUM:", NAMES[x[0]], "->", NAMES[x[1]])
    if bad:
        print("  TRANSISI ILEGAL:", [(NAMES[a], NAMES[b]) for a, b in bad])
        raise SystemExit(1)


if __name__ == "__main__":
    main()
