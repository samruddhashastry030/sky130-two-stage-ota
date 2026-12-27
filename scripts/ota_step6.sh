#!/bin/bash
# OTA step 6: check the drawing with the real bias resistor Rb, simulate it, then run mismatch
# usage: bash ota_step6.sh [corner] [temp] [runs]    default: tt 27 100 (runs=0 skips mismatch)
SCHF=${SCHEMATIC:-$HOME/ota/ota_bias.sch}; RUNS=${3:-100}
SCH=$(realpath "$SCHF" 2>/dev/null)
[ -f "$SCH" ] || { echo "Schematic not found: $SCHF"; exit 1; }
XS=${XSCHEM_BIN:-$HOME/.local/bin/xschem}
[ -x "$XS" ] || XS=$(command -v xschem)
[ -n "$XS" ] || { echo "Xschem not installed (Step 4B)"; exit 1; }
RC=$(find -L "${PDK_SEARCH:-$HOME/.ciel}" -path "*sky130A/libs.tech/xschem/xschemrc" 2>/dev/null | head -1)
[ -n "$RC" ] || { echo "PDK xschemrc not found"; exit 1; }
export PDK=sky130A PDK_ROOT=$(dirname "$(dirname "$(dirname "$(dirname "$RC")")")")
S4=${STEP4:-$HOME/ota/ota_step4.sh}
[ -f "$S4" ] || { echo "Need $S4 from Step 4"; exit 1; }
mkdir -p ~/ota/net && cd ~/ota/net && rm -f ./*.spice sim.sh || exit 1
"$XS" --rcfile "$RC" -x -q -n -s -o "$PWD" "$SCH" > xschem.log 2>&1
NL="$PWD/$(basename "$SCH" .sch).spice"
[ -s "$NL" ] || { echo "Xschem made no netlist:"; tail xschem.log; exit 1; }
python3 - "$NL" "$S4" <<'EOF' || exit 1
import re,sys
want={ # drain gate source body | W, L, multiplier
"xm1":("n1 inn tail vss","nfet_01v8",2,1,1),   "xm2":("o1 inp tail vss","nfet_01v8",2,1,1),
"xm3":("n1 n1 vdd vdd","pfet_01v8",4,1,1),     "xm4":("o1 n1 vdd vdd","pfet_01v8",4,1,1),
"xm5":("tail ibias vss vss","nfet_01v8",4,1,1),"xm6":("out o1 vdd vdd","pfet_01v8",4,1,10),
"xm7":("out ibias vss vss","nfet_01v8",4,1,5), "xm8":("ibias ibias vss vss","nfet_01v8",4,1,1),
"xrz":("o1 z vss","res_high_po_0p69",None,4.2,1),"xrb":("vdd ibias vss","res_xhigh_po_0p35",None,18.5,1),"xcc":("z out","cap_mim_m3_1",22.2,22.2,1)}
txt=re.sub(r"\n\+"," ",open(sys.argv[1]).read())
got={}; lines=[]
for l in txt.splitlines():
    if not re.match(r"x",l,re.I): continue
    t=l.lower().split(); k=next((i for i,x in enumerate(t) if x.startswith("sky130_fd_pr__")),None)
    if k is None: continue
    if t[0] in got: print(f"  two devices are both named {t[0][1:].upper()}"); sys.exit(1)
    got[t[0]]=(t[1:k],t[k][14:],dict(x.split("=",1) for x in t[k+1:] if "=" in x)); lines.append(l.lower())
bad=[]
for n,(nets,model,W,L,m) in want.items():
    s=n[1:].upper()
    if n not in got: bad.append(f"{s}: missing (check the name= property)"); continue
    gn,gm,p=got[n]; nets=nets.split()
    if n in("xrz","xrb") and gn[:2]==nets[1::-1]: gn=nets   # a resistor works either way round
    if gm!=model: bad.append(f"{s}: device is {gm}, should be {model}")
    for pin,a,b in zip({4:"DGSB",3:("end 1","end 2","body"),2:("c0","c1")}[len(nets)],gn,nets):
        if a!=b: bad.append(f"{s}: pin {pin} is on '{a}', should be '{b}'")
    for key,v in (("w",W),("l",L),("m",m)):
        if v is not None:
            try: ok=abs(float(p.get(key,"1" if key=="m" else "nan"))-v)<1e-6
            except ValueError: ok=False
            if not ok: bad.append(f"{s}: {'mult' if key=='m' else key.upper()} is {p.get(key)}, should be {v}")
bad+=[f"{n[1:].upper()}: extra device" for n in got if n not in want]
if bad:
    print("SCHEMATIC CHECK: FIX THESE"); print("\n".join("  "+b for b in bad)); sys.exit(1)
print("SCHEMATIC CHECK: PASS (11 devices, all pins and sizes match)\n")
s=open(sys.argv[2]).read()
s=s.replace("IB vdd ib 10u\n","")   # the bias now comes from Rb
a=s.index(".subckt ota "); b=s.index(".ends",a)
open("sim.sh","w").write(s[:a]+".subckt ota inp inn out vdd vss ibias\n"+"\n".join(lines)+"\n"+s[b:])
EOF
bash sim.sh "${1:-tt}" "${2:-27}" || exit 1
[ "$RUNS" -gt 0 ] || exit 0
echo; echo "Mismatch: $RUNS random runs, please wait..."
LIB=$(find -L "${PDK_SEARCH:-$HOME/.ciel}" -path "*sky130A/libs.tech/ngspice/sky130.lib.spice" 2>/dev/null | head -1)
cd ~/ota/sim && rm -f mc_*.txt
cat > mc.spice <<EOF
* mismatch: unity buffer at 1.0 V
.lib "$LIB" ${1:-tt}_mm
.temp ${2:-27}
.include ota.spice
VDD vdd 0 1.8
CL out 0 2p
VP inp 0 1.0
XO inp out out vdd 0 ib ota
.control
setseed 1
let k = 0
while k < $RUNS
reset
op
let vos = v(out)-v(inp)
let isup = -i(VDD)
print vos isup
let k = k + 1
end
.endc
.end
EOF
ngspice -b mc.spice > mc.log 2>&1
python3 - <<'EOF'
import re,statistics as st
t=open("mc.log").read()
v=[float(x)*1e3 for x in re.findall(r"^vos = (\S+)",t,re.M)]; i=[float(x)*1e6 for x in re.findall(r"^isup = (\S+)",t,re.M)]
if len(v)<2: print("FAILED:",t[-800:]); raise SystemExit(1)
print(f"Offset   ({len(v)} runs)  mean {st.mean(v):+.2f} mV   sigma {st.stdev(v):.2f} mV   worst {max(v,key=abs):+.2f} mV")
print(f"Supply current       mean {st.mean(i):.1f} uA    sigma {st.stdev(i):.2f} uA")
EOF
