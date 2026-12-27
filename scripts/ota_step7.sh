#!/bin/bash
# OTA step 7: make the layout devices from the schematic and place them (no routing yet)
# usage: bash ota_step7.sh        (add "force" to throw away an existing layout and start again)
SCH=$(realpath "${SCHEMATIC:-$HOME/ota/ota_bias.sch}" 2>/dev/null)
[ -f "$SCH" ] || { echo "Schematic not found: ~/ota/ota_bias.sch"; exit 1; }
XS=${XSCHEM_BIN:-$HOME/.local/bin/xschem}
MG=${MAGIC_BIN:-$(command -v magic)}
[ -n "$MG" ] || { echo "Magic not found. Run this inside the LibreLane nix-shell."; exit 1; }
RC=$(find -L "${PDK_SEARCH:-$HOME/.ciel}" -path "*sky130A/libs.tech/magic/sky130A.magicrc" 2>/dev/null | head -1)
[ -n "$RC" ] || { echo "PDK not found"; exit 1; }
export PDK=sky130A PDKPATH=${RC%/libs.tech/*}; export PDK_ROOT=$(dirname "$PDKPATH")
D=~/ota/layout
if [ -f $D/ota.mag ] && [ "$1" != force ]; then
  echo "A layout already exists in $D, so nothing was changed. Use: bash $0 force"; exit 1; fi
[ -d $D ] && mv $D $D.old.$(date +%s)
mkdir -p $D && cd $D || exit 1
"$XS" --rcfile "$PDKPATH/libs.tech/xschem/xschemrc" -x -q -n -s --preinit "set lvs_netlist 1; set top_is_subckt 1" -o "$PWD" "$SCH" > xschem.log 2>&1
NL=$(basename "$SCH" .sch).spice
[ -s "$NL" ] || { echo "Xschem made no netlist:"; tail xschem.log; exit 1; }
sed -i "s/^\(\*\* *\)\{0,1\}\.subckt $(basename "$SCH" .sch) /.subckt ota /I" "$NL"; [ "$NL" = ota.spice ] || mv "$NL" ota.spice
grep -q "^\.subckt ota " ota.spice || { echo "No .subckt line in the netlist"; exit 1; }
cp "$RC" .magicrc
cat > make.tcl <<'EOF'
magic::netlist_to_layout ota.spice sky130
writeall force
quit -noprompt
EOF
"$MG" -dnull -noconsole make.tcl > make.log 2>&1 < /dev/null
[ -s ota.mag ] || { echo "Magic made no layout:"; tail make.log; exit 1; }
python3 - <<'EOF' || exit 1
import re,glob
# The PDK generator draws the resistor implants narrower than the 1.27 um rule, so widen them with a mask hint
for f in glob.glob("*res_*high_po*.mag"):
    c=open(f).read(); L="URPM" if "xhigh" in f else "RPM"
    X=[list(map(int,r)) for r in re.findall(r"rect (-?\d+) (-?\d+) (-?\d+) (-?\d+)",c.split("polycontact >>\n")[1].split("<<")[0])]
    y=max(r[3] for r in X)+40
    c=re.sub(r"<< error_[ps] >>\n(rect.*\n)*","",c)
    c=c.replace("<< properties >>\n",f"<< properties >>\nstring MASKHINTS_{L} -128 {-y} 128 {y}\n",1)
    if "res_xhigh_po_0p35" in f:   # its guard ring also sits too close: move the two sides out by 0.17 um
        far=lambda v: v+(34 if v>0 else -34) if abs(v) in (131,165,201) else v
        c=re.sub(r"rect (-?\d+) (-?\d+) (-?\d+) (-?\d+)",lambda m:f"rect {far(int(m[1]))} {m[2]} {far(int(m[3]))} {m[4]}",c)
        c=re.sub(r"FIXED_BBOX -148 (-?\d+) 148",r"FIXED_BBOX -182 \1 182",c)
    open(f,"w").write(c)
# centre of each device in um
P={"XRb":(0,14),"XM8":(5,3.5),"XM5":(11,3.5),"XM1":(5,13),"XM2":(11,13),"XM3":(5,22.5),"XM4":(11,22.5),
   "XRz":(16.5,20),"XM7":(22,13.5),"XCc":(14,42),"XM6":(31,28)}
pads={"vdd":(-5,52),"vss":(-5,0),"inn":(-5,13),"inp":(-5,10),"out":(35,14)}
t=open("ota.mag").read()
t=re.sub(r"<< error_[ps] >>\n(rect.*\n)*","",t)
got=set()
def mv(m):
    n=m[2]; got.add(n); x,y=P[n]
    return f"{m[1]}{m[2]}\n{m[3]}transform 1 0 {round(x*200)} 0 1 {round(y*200)}\n"
t=re.sub(r"(use \S+\s+)(\S+)\n((?:timestamp.*\n)?)transform .*\n",mv,t)
if got!=set(P): print("Devices do not match:",got^set(P)); raise SystemExit(1)
old={}
for m in re.finditer(r"flabel metal1 (-?\d+) (-?\d+) (-?\d+) (-?\d+) (.*) (\w+)\n",t): old[m[6]]=m.group(1,2,3,4)
for n,b in old.items():
    x,y=[round(c*200) for c in pads[n]]
    new=f"{x} {y} {x+200} {y+200}"
    t=t.replace("rect "+" ".join(b)+"\n",f"rect  {new}\n",1).replace("flabel metal1 "+" ".join(b),"flabel metal1 "+new,1)
open("ota.mag","w").write(t.replace("rect  ","rect "))
EOF
cat > check.tcl <<'EOF'
load ota
select top cell
expand
drc style drc(full)
drc on
drc check
drc catchup
puts "RESULT_DRC [drc list count total]"
foreach {w b} [drc listall why] {puts "RESULT_WHY $w ([llength $b])"}
select top cell
puts "RESULT_BOX [box size]"
quit -noprompt
EOF
"$MG" -dnull -noconsole check.tcl > check.log 2>&1 < /dev/null
N=$(sed -n 's/^RESULT_DRC //p' check.log)
[ -n "$N" ] || { echo "The DRC check did not run:"; tail check.log; exit 1; }
echo "Devices placed: $(grep -c '^use ' ota.mag) of 11"
echo "DRC errors: $N"; sed -n 's/^RESULT_WHY /  /p' check.log
echo "Layout: $D/ota.mag"
echo "Open it with:  cd $D && magic -d XR ota.mag"
