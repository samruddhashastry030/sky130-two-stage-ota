#!/bin/bash
# OTA step 1 test + step 2 gm/Id characterisation, SKY130
ROOT=${PDK_SEARCH:-$HOME/.ciel}
LIB=$(find -L "$ROOT" -path "*sky130A/libs.tech/ngspice/sky130.lib.spice" 2>/dev/null | head -1)
[ -z "$LIB" ] && { echo "PDK not found under $ROOT"; exit 1; }
command -v ngspice >/dev/null || { echo "ngspice not installed"; exit 1; }
mkdir -p ~/ota/sim && cd ~/ota/sim || exit 1
for T in nfet_01v8 nfet_01v8_lvt pfet_01v8; do
  S=""; [ $T = pfet_01v8 ] && S="-"
  for L in 0.5 1 2; do
    M="@m.xm1.msky130_fd_pr__$T"
    cat > c.spice <<EOF
* gm/Id sweep
.lib "$LIB" tt
VG g 0 0
VD d 0 ${S}0.9
XM1 d g 0 0 sky130_fd_pr__$T L=$L W=5 nf=1
.control
save i(VD) $M[gm] $M[gds] $M[vth]
dc VG ${S}0.2 ${S}1.4 ${S}0.01
set wr_singlescale
wrdata gmid_${T}_L$L.txt i(VD) $M[gm] $M[gds] $M[vth]
.endc
.end
EOF
    rm -f gmid_${T}_L$L.txt
    ngspice -b c.spice > log_${T}_L$L.txt 2>&1
    [ -s gmid_${T}_L$L.txt ] || { echo "FAILED: $T L=$L"; tail -15 log_${T}_L$L.txt; exit 1; }
  done
done
python3 - <<'EOF'
print(f"{'device':15}{'L':>5}{'gm/Id':>7}{'|VGS|':>8}{'|Vth|':>8}{'Id/W uA/um':>12}{'gm/gds':>8}")
for t in ("nfet_01v8","nfet_01v8_lvt","pfet_01v8"):
    for L in ("0.5","1","2"):
        R=[[float(x) for x in l.split()] for l in open(f"gmid_{t}_L{L}.txt")]
        R=[(abs(v),abs(i),gm,gds,abs(vt)) for v,i,gm,gds,vt in R]
        for target in (10,12,15):
            for a,b in zip(R,R[1:]):
                x,y=a[2]/a[1],b[2]/b[1]
                if x>=target>y:
                    f=(x-target)/(x-y); v,i,gm,gds,vt=[p+f*(q-p) for p,q in zip(a,b)]
                    print(f"{t:15}{L:>5}{target:>7}{v:8.3f}{vt:8.3f}{i*1e6/5:12.3f}{gm/gds:8.0f}")
                    break
EOF
