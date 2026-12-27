#!/bin/bash
# OTA step 4: two-stage Miller OTA with real SKY130 Rz and Cc, 1.8 V, CL = 2 pF
# usage: bash ota_step4.sh [corner] [temp]     default: tt 27
CORNER=${1:-tt}; TEMP=${2:-27}
ROOT=${PDK_SEARCH:-$HOME/.ciel}
LIB=$(find -L "$ROOT" -path "*sky130A/libs.tech/ngspice/sky130.lib.spice" 2>/dev/null | head -1)
[ -z "$LIB" ] && { echo "PDK not found under $ROOT"; exit 1; }
command -v ngspice >/dev/null || { echo "ngspice not installed"; exit 1; }
mkdir -p ~/ota/sim && cd ~/ota/sim || exit 1
# ---------------- the circuit: edit sizes here ----------------
cat > ota.spice <<'EOF'
.subckt ota inp inn out vdd vss ibias
* first stage: M1 gate = inverting input, M2 gate = non-inverting input
XM1 n1  inn tail vss sky130_fd_pr__nfet_01v8 L=1 W=2 nf=1
XM2 o1  inp tail vss sky130_fd_pr__nfet_01v8 L=1 W=2 nf=1
XM3 n1  n1  vdd  vdd sky130_fd_pr__pfet_01v8 L=1 W=4 nf=1
XM4 o1  n1  vdd  vdd sky130_fd_pr__pfet_01v8 L=1 W=4 nf=1
* bias mirror: 10 uA in, 10 uA tail, 50 uA second stage
XM8 ibias ibias vss vss sky130_fd_pr__nfet_01v8 L=1 W=4 nf=1
XM5 tail  ibias vss vss sky130_fd_pr__nfet_01v8 L=1 W=4 nf=1
XM7 out   ibias vss vss sky130_fd_pr__nfet_01v8 L=1 W=4 nf=1 m=5
* second stage
XM6 out o1 vdd vdd sky130_fd_pr__pfet_01v8 L=1 W=4 nf=1 m=10
* compensation: poly resistor (~2.5k) and MIM capacitor (~1 pF)
XRZ o1 z vss sky130_fd_pr__res_high_po_0p69 L=4.2 mult=1 m=1
XCC z out sky130_fd_pr__cap_mim_m3_1 W=22.2 L=22.2 MF=1 m=1
.ends
EOF
# --------------------------------------------------------------
hdr() { cat <<EOF
* $1
.lib "$LIB" $CORNER
.temp $TEMP
.include ota.spice
VDD vdd 0 1.8
IB vdd ib 10u
CL out 0 2p
EOF
}
P=msky130_fd_pr__pfet_01v8; N=msky130_fd_pr__nfet_01v8
OPS=""
for k in 1 2 3 4 5 6 7 8; do
  case $k in 3|4|6) D="@m.xo.xm$k.$P";; *) D="@m.xo.xm$k.$N";; esac
  OPS="$OPS
wrdata op_m$k.txt $D[id] $D[gm] $D[vgs] $D[vds] $D[vdsat]"
done
{ hdr "op + ac"; cat <<EOF
VP inp 0 dc 1.0 ac 1
XO inp inn out vdd 0 ib ota
LFB out inn 1G
CFB inn 0 1G
.control
op
let itotal = -i(VDD)
wrdata op_sys.txt itotal v(out)
$OPS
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
for f in op_sys op_m1 op_m8 ac vcm_1.00 swing slew; do
  [ -s $f.txt ] || { echo "FAILED: no $f.txt. Last lines of the logs:"; tail -n 12 t?.log; exit 1; }
done
echo "=== corner $CORNER, $TEMP C ==="
python3 - <<'EOF'
import math,glob
rd=lambda f:[[float(x) for x in l.split()] for l in open(f) if l.strip()]
print(f"{'dev':4}{'Id uA':>8}{'gm uS':>8}{'gm/Id':>7}{'|VGS|':>7}{'|VDS|':>7}{'|Vdsat|':>8}  region")
for k in range(1,9):
    n=f"M{k}"; i,g,vgs,vds,vs=[abs(x) for x in rd(f"op_m{k}.txt")[0][1::2]]
    print(f"{n:4}{i*1e6:8.2f}{g*1e6:8.1f}{g/i:7.1f}{vgs:7.3f}{vds:7.3f}{vs:8.3f}  {'sat' if vds>vs else 'NOT SATURATED'}")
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
ok=lambda c:"PASS" if c else "MISS"
print()
print(f"DC gain       {A0:7.1f} dB     spec >= 60      {ok(A0>=60)}")
print(f"UGB           {u/1e6:7.2f} MHz    spec >= 5       {ok(u>=5e6)}")
print(f"Phase margin  {pm:7.1f} deg    spec >= 60      {ok(pm>=60)}")
print(f"Power         {P:7.3f} mW     spec < 1        {ok(P<1)}")
print(f"ICMR          {ic[0]:.2f}-{ic[1]:.2f} V    spec 0.6-1.4    {ok(ic[0]<=.6 and ic[1]>=1.4)}")
print(f"Output swing  {sw[0]:.2f}-{sw[1]:.2f} V    spec 0.3-1.5    {ok(sw[0]<=.3 and sw[1]>=1.5)}")
print(f"Slew rate     +{sp:.1f} / -{sn:.1f} V/us    (no spec given)")
EOF
