#!/bin/bash
# OTA step 8: check the saved layout with DRC, then compare it with the schematic (LVS)
# version 2
# usage, inside the LibreLane nix-shell:  bash ota_step8.sh
MG=${MAGIC_BIN:-$(command -v magic)}; NG=${NETGEN_BIN:-$(command -v netgen)}
[ -n "$MG" ] && [ -n "$NG" ] || { echo "Magic or Netgen not found. Run this inside the LibreLane nix-shell."; exit 1; }
RC=$(find -L "${PDK_SEARCH:-$HOME/.ciel}" -path "*sky130A/libs.tech/magic/sky130A.magicrc" 2>/dev/null | head -1)
[ -n "$RC" ] || { echo "PDK not found"; exit 1; }
export PDK=sky130A PDKPATH=${RC%/libs.tech/*}; export PDK_ROOT=$(dirname "$PDKPATH")
cd ~/ota/layout 2>/dev/null && [ -f ota.mag ] && [ -f ota.spice ] || { echo "No layout yet. Run Step 7 first."; exit 1; }
rm -f ./*.ext lvs_layout.spice lvs.out
cat > check8.tcl <<'EOF'
load ota
select top cell
expand
drc style drc(full)
drc on
drc check
drc catchup
puts "RESULT_DRC [drc list count total]"
foreach {w b} [drc listall why] {puts "RESULT_WHY $w, near [lmap i [lindex $b 0] {expr {$i*0.005}}] um"}
quit -noprompt
EOF
# extraction needs its own Magic session: 8.3.623 skips the resistors if DRC ran first
cat > ext8.tcl <<'EOF'
load ota
extract do local
extract all
ext2spice lvs
ext2spice -o lvs_layout.spice
quit -noprompt
EOF
"$MG" -dnull -noconsole check8.tcl > check8.log 2>&1 < /dev/null
"$MG" -dnull -noconsole ext8.tcl > ext8.log 2>&1 < /dev/null
N=$(sed -n 's/^RESULT_DRC //p' check8.log)
[ -n "$N" ] && [ -s lvs_layout.spice ] || { echo "Magic failed:"; tail check8.log ext8.log; exit 1; }
echo "Step 8 check, version 2"; echo "DRC errors: $N"; sed -n 's/^RESULT_WHY /  /p' check8.log
"$NG" -batch lvs "lvs_layout.spice ota" "ota.spice ota" "$PDKPATH/libs.tech/netgen/sky130A_setup.tcl" lvs.out > lvs.log 2>&1 < /dev/null
[ -s lvs.out ] || { echo "Netgen failed:"; tail lvs.log; exit 1; }
if grep -q "Circuits match uniquely" lvs.out && ! grep -qiE "property errors|do not match|failed pin" lvs.out; then
  echo "LVS: PASS (layout matches the schematic)"
else
  echo "LVS: NOT MATCHING YET"
  sed -n '/Subcircuit summary/,$p' lvs.out | grep -vE "^ *$" | head -45
  echo "Full report: ~/ota/layout/lvs.out"
fi
