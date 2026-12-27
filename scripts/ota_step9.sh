#!/bin/bash
# OTA step 9: extract the wiring capacitance from the layout and compare before / after layout
# usage, inside the LibreLane nix-shell:  bash ota_step9.sh [corner] [temp]     default: tt 27
CORNER=${1:-tt}; TEMP=${2:-27}
MG=${MAGIC_BIN:-$(command -v magic)}; NGS=$(command -v ngspice)
[ -n "$MG" ] || { echo "Magic not found. Run this inside the LibreLane nix-shell."; exit 1; }
[ -n "$NGS" ] || { echo "ngspice not found"; exit 1; }
ROOT=${PDK_SEARCH:-$HOME/.ciel}
LIB=$(find -L "$ROOT" -path "*sky130A/libs.tech/ngspice/sky130.lib.spice" 2>/dev/null | head -1)
[ -n "$LIB" ] || { echo "PDK not found under $ROOT"; exit 1; }
export PDK=sky130A PDKPATH=${LIB%/libs.tech/*}; export PDK_ROOT=$(dirname "$PDKPATH")
L=~/ota/layout
[ -f $L/ota.mag ] && [ -f $L/ota.spice ] || { echo "No layout yet. Run Steps 7 and 8 first."; exit 1; }
rm -rf ~/ota/pex && mkdir -p ~/ota/pex && cd ~/ota/pex || exit 1
cp $L/*.mag $L/.magicrc .
cat > pex.tcl <<'EOF'
load ota
flatten ota_pex
load ota_pex
select top cell
extract do local
extract all
ext2spice lvs
ext2spice cthresh 0
ext2spice -o ota_pex.spice
quit -noprompt
EOF
echo "Extracting the layout..."
"$MG" -dnull -noconsole pex.tcl > pex.log 2>&1 < /dev/null
[ -s ota_pex.spice ] || { echo "Extraction failed:"; tail pex.log; exit 1; }
python3 - <<'EOF' || exit 1
import re
def load(f): return re.sub(r"\n\+"," ",open(f).read())
SI={"f":1e-15,"p":1e-12,"a":1e-18,"n":1e-9,"u":1e-6}
def num(v):
    m=re.match(r"([-\d.eE+]+)([a-z]?)",v); return float(m[1])*SI.get(m[2],1)
pex=load("ota_pex.spice"); sch=load("../layout/ota.spice")
dev=[l for l in pex.splitlines() if re.match(r"X\S+ .*sky130_fd_pr__",l)]
caps=[l.split() for l in pex.splitlines() if re.match(r"C\d",l)]
if len(dev)!=24: print(f"Expected 24 devices (M6 counts as 10, M7 as 5), found {len(dev)}"); raise SystemExit(1)
if not caps: print("No wiring capacitance was extracted"); raise SystemExit(1)
P=re.search(r"\.subckt ota_pex (.*)",pex,re.I)[1].split()
if set(P)!={"inn","inp","out","vdd","vss"}: print("Unexpected pins:",P); raise SystemExit(1)
Q=re.search(r"\.subckt ota (.*)",sch,re.I)[1].split()
wrap=".subckt ota inp inn out vdd vss ibias\nXL %s %s\n.ends\n"
open("post.spice","w").write(pex.replace(".end\n","\n")+"\n"+wrap%(" ".join(P),"ota_pex"))
body=re.sub(r"\.subckt ota ",".subckt ota_sch ",sch,flags=re.I)
body="\n".join(l for l in body.splitlines() if not re.match(r"\.end\s*$",l,re.I))
open("pre.spice","w").write(body+"\n"+wrap%(" ".join(Q),"ota_sch"))
print(f"Extracted 24 devices and {len(caps)} wiring capacitors")
print("Largest wiring capacitors:")
for c in sorted(caps,key=lambda c:-num(c[3]))[:5]: print(f"  {c[1]:>14} - {c[2]:<14} {num(c[3])*1e15:7.1f} fF")
EOF
run() { # $1 = circuit file
CKT=$1
hdr() { cat <<EOF
* $1
.lib "$LIB" $CORNER
.temp $TEMP
.include $CKT
VDD vdd 0 1.8
CL out 0 2p
EOF
}
P=msky130_fd_pr__pfet_01v8; N=msky130_fd_pr__nfet_01v8
{ hdr "op + ac"; cat <<EOF
VP inp 0 dc 1.0 ac 1
XO inp inn out vdd 0 ib ota
LFB out inn 1G
CFB inn 0 1G
.control
op
let itotal = -i(VDD)
wrdata op_sys.txt itotal v(out)
ac dec 50 1 1G
set wr_singlescale
wrdata ac.txt vdb(out) cph(out)
.endc
.end
EOF
} > t1.spice
SW=""
VCMS=$(LC_ALL=C seq 0.50 0.02 1.60)
for v in $VCMS; do SW="$SW
alter VP dc = $v
ac dec 20 1 1G
wrdata vcm_$v.txt vdb(out) cph(out)"; done
{ hdr "icmr: repeat the ac test at each input common-mode voltage"; cat <<EOF
VP inp 0 dc 1.0 ac 1
XO inp inn out vdd 0 ib ota
LFB out inn 1G
CFB inn 0 1G
.control
set wr_singlescale
$SW
.endc
.end
EOF
} > t2.spice
{ hdr "swing: ideal gain of -1 around 1.0 V"; cat <<EOF
VP inp 0 1.0
VI in 0 1.0
EFB inn 0 vol='0.5*(v(out)+v(in))'
XO inp inn out vdd 0 ib ota
.control
set wr_singlescale
dc VI 0.2 2.0 0.005
wrdata swing.txt v(out)
.endc
.end
EOF
} > t3.spice
{ hdr "slew: 0.95 to 1.20 V step"; cat <<EOF
VP inp 0 pulse(0.95 1.2 0.2u 1n 1n 1u 4u)
XO inp out out vdd 0 ib ota
.control
set wr_singlescale
tran 1n 2.2u
wrdata slew.txt v(out)
.endc
.end
EOF
} > t4.spice
rm -f op_sys.txt op_m?.txt ac.txt vcm_*.txt swing.txt slew.txt
for t in 1 2 3 4; do ngspice -b t$t.spice > t$t.log 2>&1; done
for f in op_sys ac vcm_1.00 swing slew; do
  [ -s $f.txt ] || { echo "FAILED: no $f.txt. Last lines of the logs:"; tail -n 12 t?.log; exit 1; }
done
python3 - <<'EOF'
import math,glob
rd=lambda f:[[float(x) for x in l.split()] for l in open(f) if l.strip()]
s=rd("op_sys.txt")[0]; P=s[1]*1.8*1e3
def acres(fn):
    ac=rd(fn); u=pm=0.0
    for a,b in zip(ac,ac[1:]):
        if a[1]>0>=b[1]:
            f=a[1]/(a[1]-b[1]); u=a[0]*(b[0]/a[0])**f
            pm=180+math.degrees(a[2]+f*(b[2]-a[2])-ac[0][2]); break
    return ac[0][1],u,pm
A0,u,pm=acres("ac.txt")
def longest(items):          # items: (value, good) in sweep order
    best=run=[]
    for v,g in items:
        run=run+[v] if g else []
        if len(run)>len(best): best=run
    return (min(best),max(best)) if best else (float('nan'),)*2
# ICMR = input voltages where gain >= 60 dB, UGB >= 5 MHz and PM >= 60 deg all hold
V=[]
for fn in sorted(glob.glob("vcm_*.txt")):
    g,f,p=acres(fn); V.append((float(fn[4:-4]),g>=60 and f>=5e6 and p>=60))
ic=longest(V)
# swing = output voltages where the closed-loop slope error stays under 0.2 % (gain >= 60 dB)
d=rd("swing.txt")
sw=longest([((a[1]+b[1])/2,abs((b[1]-a[1])/(b[0]-a[0])+1)<0.002) for a,b in zip(d,d[1:])])
d=rd("slew.txt")
def cross(v,t0,up):
    for a,b in zip(d,d[1:]):
        if a[0]>=t0 and ((a[1]<v<=b[1]) if up else (a[1]>v>=b[1])):
            return a[0]+(v-a[1])/(b[1]-a[1])*(b[0]-a[0])
    return float('nan')
lo,hi=1.0,1.15
sp=(hi-lo)/(cross(hi,0.2e-6,True)-cross(lo,0.2e-6,True))/1e6
sn=(hi-lo)/(cross(lo,1.2e-6,False)-cross(hi,1.2e-6,False))/1e6
import json
json.dump(dict(A0=A0,u=u,pm=pm,P=P,ic=ic,sw=sw,sp=sp,sn=sn),open("result.json","w"))
EOF
mv result.json result_${1%.spice}.json
}
echo "Simulating before layout..."; run pre.spice
echo "Simulating after layout..."; run post.spice
echo; echo "=== corner $CORNER, $TEMP C ==="
python3 - <<'EOF'
import json
a,b=[json.load(open(f"result_{k}.json")) for k in ("pre","post")]
ok=lambda c:"PASS" if c else "MISS"
print(f"{'':15}{'schematic':>13}{'layout':>13}   {'spec':<14}layout result")
def row(n,k,f,s,t,sc=1): print(f"{n:15}{f%(a[k]*sc):>13}{f%(b[k]*sc):>13}   {s:<14}{t}")
def rng(n,k,s,t): print(f"{n:15}{'%.2f-%.2f'%tuple(a[k]):>13}{'%.2f-%.2f'%tuple(b[k]):>13}   {s:<14}{t}")
row("DC gain dB","A0","%.1f",">= 60",ok(b["A0"]>=60))
row("UGB MHz","u","%.2f",">= 5",ok(b["u"]>=5e6),1e-6)
row("Phase margin","pm","%.1f",">= 60",ok(b["pm"]>=60))
row("Power mW","P","%.3f","< 1",ok(b["P"]<1))
rng("ICMR V","ic","0.6-1.4",ok(b["ic"][0]<=.6 and b["ic"][1]>=1.4))
rng("Output swing V","sw","0.3-1.5",ok(b["sw"][0]<=.3 and b["sw"][1]>=1.5))
row("Slew + V/us","sp","%.1f","none","")
row("Slew - V/us","sn","%.1f","none","")
EOF
