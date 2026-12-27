# OTA step 8: routing, one net at a time. In Magic's console:   source ~/ota/ota_route.tcl
# then:   ota_net vss      ota_net vdd      ...      or   ota_net all
# All numbers are microns: left bottom right top.
proc seg {layer x1 y1 x2 y2} { box ${x1}um ${y1}um ${x2}um ${y2}um ; paint $layer }
proc v1 {x y} {                          ;# metal1 to metal2, with the metal overlap the rules ask for
  seg metal1 [expr $x-0.13] [expr $y-0.20] [expr $x+0.13] [expr $y+0.20]
  seg metal2 [expr $x-0.17] [expr $y-0.16] [expr $x+0.17] [expr $y+0.16]
  seg via1   [expr $x-0.13] [expr $y-0.16] [expr $x+0.13] [expr $y+0.16]
}
proc tapv {x y} { seg viali [expr $x-0.085] [expr $y-0.085] [expr $x+0.085] [expr $y+0.085] } ;# guard ring to metal1

# ground: bottom rail, sources of M8 M5 M7, and every p-type guard ring
proc net_vss {} {
  seg metal1 -5 0 23.3 0.4
  foreach x {4.23 10.23} { seg metal1 [expr $x-0.13] 0 [expr $x+0.13] 5.5 ; tapv $x 0.67 }
  seg metal1 21.10 0 21.36 25.6 ; tapv 21.23 0.535
  foreach x {3.785 9.785} {               ;# rings of M1 and M2
    seg metal1 [expr $x-0.145] 0 [expr $x+0.145] 11.5
    tapv $x 3.5 ; tapv $x 11.6 ; seg metal1 [expr $x-0.145] 11.4 [expr $x+0.145] 11.8
  }
  seg metal1 0.76 0 1.06 2.6 ; tapv 0.91 2.4          ;# ring of Rb
  seg metal1 15.44 0 15.74 15.9 ; tapv 15.59 15.7     ;# ring of Rz
}
# supply: metal2 rail at y=27, sources of M3 M4 M6, n-well rings, top of Rb
proc net_vdd {} {
  seg metal2 -4.7 26.8 31.95 27.2
  seg metal1 -4.7 26.8 -4.3 52.5 ; v1 -4.5 27
  seg metal1 -0.13 25.0 0.13 27.2 ; v1 0 27
  foreach x {4.23 10.23} { seg metal1 [expr $x-0.13] 20.5 [expr $x+0.13] 27.2 ; tapv $x 25.33 ; v1 $x 27 }
  seg metal1 31.64 2.7 31.90 53.3 ; v1 31.77 27
  foreach y {5 15 25 35 45} { seg metal1 31.64 [expr $y-0.2] 32.36 [expr $y+0.2] ; tapv 32.215 $y }
}
# bias: bottom of Rb, M8 diode, gates of M5 and M7
proc net_ibias {} {
  seg metal2 -0.2 3.8 2.15 4.2 ; v1 0 4
  seg metal2 1.85 3.8 2.15 7.35
  seg metal2 1.85 7.05 22.2 7.35
  seg metal1 5.64 1.5 5.90 7.36 ; seg metal1 4.9 5.69 5.90 5.95 ; v1 5.77 7.2
  seg metal1 10.85 5.7 11.15 7.36 ; v1 11 7.2
  seg metal1 21.85 1.0 22.15 26.0 ; v1 22 7.2
}
# sources of M1 and M2 to the drain of M5
proc net_tail {} {
  seg metal2 4.0 8.84 12.0 9.16
  foreach x {4.23 10.23} { seg metal1 [expr $x-0.13] 8.8 [expr $x+0.13] 14 ; v1 $x 9 }
  seg metal1 11.64 1.5 11.90 9.2 ; v1 11.77 9
}
# M1 drain, M3 diode, M4 gate
proc net_n1 {} {
  seg metal1 5.64 12 5.90 24.5
  seg metal1 4.9 20.05 11.1 20.31
}
# M2 and M4 drains, bottom of Rz, gates of M6
proc net_o1 {} {
  seg metal1 11.64 12 11.90 24.5 ; v1 11.77 16.9
  seg metal2 11.6 16.74 31.2 17.06 ; v1 16.5 16.9
  seg metal1 30.85 2.3 31.15 53.7 ; v1 31 16.9
}
# top of Rz up to the capacitor's top plate, on metal4
proc net_z {} {
  seg via1 16.3 22.8 16.7 23.2 ; seg metal2 16.2 22.7 16.8 23.3
  seg via2 16.3 22.8 16.7 23.2 ; seg metal3 16.2 22.7 16.8 23.3
  seg via3 16.3 22.8 16.7 23.2 ; seg metal4 16.2 22.7 16.8 32
}
# M6 and M7 drains, capacitor bottom plate, output pin
proc net_out {} {
  seg metal1 22.64 1.3 22.90 25.6 ; v1 22.77 14.5
  seg metal1 30.10 2.7 30.36 53.3 ; v1 30.23 14.5
  seg metal2 22.6 14.34 35.7 14.66 ; seg via1 35.3 14.3 35.7 14.7 ; seg metal2 35.2 14.2 35.8 14.8
  seg metal3 25.3 14.1 26.1 31 ; seg via2 25.5 14.3 25.9 14.7 ; seg metal2 25.4 14.2 26.0 14.8
}
proc net_inn {} {
  seg via1 -4.7 13.3 -4.3 13.7 ; seg metal2 -4.8 13.2 -4.2 14.43
  seg metal2 -4.8 14.11 5.2 14.43
  seg metal1 4.8 14.09 5.2 14.45 ; v1 5 14.27
}
proc net_inp {} {
  seg via1 -4.7 10.3 -4.3 10.7 ; seg metal2 -4.8 10.2 -4.2 10.8
  seg metal2 -4.8 10.34 11.2 10.66
  seg metal1 10.85 10.3 11.15 11.8 ; v1 11 10.5
}
proc ota_net {args} {
  set all {vss vdd ibias tail n1 o1 z out inn inp}
  if {$args eq "all"} { set args $all }
  foreach n $args {
    if {$n ni $all} { puts "Unknown net $n. Choose from: $all, or all" ; continue }
    net_$n ; puts "Routed $n"
  }
}
puts "Ready. Type: ota_net vss   (then vdd ibias tail n1 o1 z out inn inp)"
