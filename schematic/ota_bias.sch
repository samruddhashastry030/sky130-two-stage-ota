v {xschem version=3.4.8RC file_version=1.3}
G {}
K {}
V {}
S {}
F {}
E {}
N -290 -160 -120 -160 {lab=n1}
N -330 -130 -330 30 {lab=n1}
N -210 -160 -210 -90 {lab=n1}
N -330 -90 -210 -90 {lab=n1}
N -80 -130 -80 30 {lab=o1}
N -330 90 -330 120 {lab=tail}
N -330 120 -80 120 {lab=tail}
N -80 90 -80 120 {lab=tail}
N -190 120 -190 170 {lab=tail}
N -390 200 -230 200 {lab=ibias}
N -290 200 -290 260 {lab=ibias}
N -290 260 60 260 {lab=ibias}
N 60 200 60 260 {lab=ibias}
N 60 200 130 200 {lab=ibias}
N 170 -120 170 170 {lab=out}
N -450 -220 170 -220 {lab=vdd}
N 170 -220 170 -180 {lab=vdd}
N -80 -220 -80 -190 {lab=vdd}
N -330 -220 -330 -190 {lab=vdd}
N -370 -160 -330 -160 {lab=vdd}
N -370 -200 -370 -160 {lab=vdd}
N -370 -200 -330 -200 {lab=vdd}
N -80 -160 -40 -160 {lab=vdd}
N -40 -200 -40 -160 {lab=vdd}
N -80 -200 -40 -200 {lab=vdd}
N 170 -150 200 -150 {lab=vdd}
N 200 -190 200 -150 {lab=vdd}
N 170 -190 200 -190 {lab=vdd}
N 150 -50 170 -50 {lab=out}
N 40 -50 90 -50 {lab=z}
N -80 -50 -20 -50 {lab=o1}
N -20 -150 130 -150 {lab=o1}
N -20 -150 -20 -100 {lab=o1}
N -50 -100 -20 -100 {lab=o1}
N -50 -100 -50 -50 {lab=o1}
N -510 190 -470 190 {lab=vss}
N -510 190 -510 240 {lab=vss}
N -510 240 -470 240 {lab=vss}
N 170 230 170 280 {lab=vss}
N -530 290 170 290 {lab=vss}
N 170 280 170 290 {lab=vss}
N -190 230 -190 290 {lab=vss}
N -190 200 -150 200 {lab=vss}
N -150 200 -150 240 {lab=vss}
N -190 240 -150 240 {lab=vss}
N -420 60 -370 60 {lab=inn}
N -470 140 -470 160 {lab=ibias}
N -410 150 -410 190 {lab=ibias}
N -470 150 -410 150 {lab=ibias}
N -40 60 -10 60 {lab=inp}
N 170 60 240 60 {lab=out}
N 170 200 210 200 {lab=vss}
N 210 200 210 260 {lab=vss}
N 170 260 210 260 {lab=vss}
N -470 220 -470 290 {lab=vss}
N -430 190 -420 190 {lab=ibias}
N -420 190 -420 200 {lab=ibias}
N -420 200 -390 200 {lab=ibias}
N -410 190 -410 200 {lab=ibias}
N -430 -220 -430 -150 {lab=vdd}
N -470 -150 -430 -150 {lab=vdd}
N -470 -150 -470 -40 {lab=vdd}
N -470 20 -470 140 {lab=ibias}
C {sky130_fd_pr/pfet_01v8.sym} -310 -160 0 1 {name=M3
W=4
L=1
nf=1
mult=1
ad="expr('int((@nf + 1)/2) * @W / @nf * 0.29')"
pd="expr('2*int((@nf + 1)/2) * (@W / @nf + 0.29)')"
as="expr('int((@nf + 2)/2) * @W / @nf * 0.29')"
ps="expr('2*int((@nf + 2)/2) * (@W / @nf + 0.29)')"
nrd="expr('0.29 / @W ')" nrs="expr('0.29 / @W ')"
sa=0 sb=0 sd=0
model=pfet_01v8
spiceprefix=X
}
C {sky130_fd_pr/pfet_01v8.sym} 150 -150 0 0 {name=M6
W=4
L=1
nf=1
mult=10
ad="expr('int((@nf + 1)/2) * @W / @nf * 0.29')"
pd="expr('2*int((@nf + 1)/2) * (@W / @nf + 0.29)')"
as="expr('int((@nf + 2)/2) * @W / @nf * 0.29')"
ps="expr('2*int((@nf + 2)/2) * (@W / @nf + 0.29)')"
nrd="expr('0.29 / @W ')" nrs="expr('0.29 / @W ')"
sa=0 sb=0 sd=0
model=pfet_01v8
spiceprefix=X
}
C {sky130_fd_pr/pfet_01v8.sym} -100 -160 0 0 {name=M4
W=4
L=1
nf=1
mult=1
ad="expr('int((@nf + 1)/2) * @W / @nf * 0.29')"
pd="expr('2*int((@nf + 1)/2) * (@W / @nf + 0.29)')"
as="expr('int((@nf + 2)/2) * @W / @nf * 0.29')"
ps="expr('2*int((@nf + 2)/2) * (@W / @nf + 0.29)')"
nrd="expr('0.29 / @W ')" nrs="expr('0.29 / @W ')"
sa=0 sb=0 sd=0
model=pfet_01v8
spiceprefix=X
}
C {sky130_fd_pr/nfet_01v8.sym} -450 190 0 1 {name=M8
W=4
L=1
nf=1 
mult=1
ad="expr('int((@nf + 1)/2) * @W / @nf * 0.29')"
pd="expr('2*int((@nf + 1)/2) * (@W / @nf + 0.29)')"
as="expr('int((@nf + 2)/2) * @W / @nf * 0.29')"
ps="expr('2*int((@nf + 2)/2) * (@W / @nf + 0.29)')"
nrd="expr('0.29 / @W ')" nrs="expr('0.29 / @W ')"
sa=0 sb=0 sd=0
model=nfet_01v8
spiceprefix=X
}
C {sky130_fd_pr/nfet_01v8.sym} 150 200 0 0 {name=M7
W=4
L=1
nf=1 
mult=5
ad="expr('int((@nf + 1)/2) * @W / @nf * 0.29')"
pd="expr('2*int((@nf + 1)/2) * (@W / @nf + 0.29)')"
as="expr('int((@nf + 2)/2) * @W / @nf * 0.29')"
ps="expr('2*int((@nf + 2)/2) * (@W / @nf + 0.29)')"
nrd="expr('0.29 / @W ')" nrs="expr('0.29 / @W ')"
sa=0 sb=0 sd=0
model=nfet_01v8
spiceprefix=X
}
C {sky130_fd_pr/nfet_01v8.sym} -350 60 0 0 {name=M1
W=2
L=1
nf=1 
mult=1
ad="expr('int((@nf + 1)/2) * @W / @nf * 0.29')"
pd="expr('2*int((@nf + 1)/2) * (@W / @nf + 0.29)')"
as="expr('int((@nf + 2)/2) * @W / @nf * 0.29')"
ps="expr('2*int((@nf + 2)/2) * (@W / @nf + 0.29)')"
nrd="expr('0.29 / @W ')" nrs="expr('0.29 / @W ')"
sa=0 sb=0 sd=0
model=nfet_01v8
spiceprefix=X
}
C {sky130_fd_pr/nfet_01v8.sym} -60 60 0 1 {name=M2
W=2
L=1
nf=1 
mult=1
ad="expr('int((@nf + 1)/2) * @W / @nf * 0.29')"
pd="expr('2*int((@nf + 1)/2) * (@W / @nf + 0.29)')"
as="expr('int((@nf + 2)/2) * @W / @nf * 0.29')"
ps="expr('2*int((@nf + 2)/2) * (@W / @nf + 0.29)')"
nrd="expr('0.29 / @W ')" nrs="expr('0.29 / @W ')"
sa=0 sb=0 sd=0
model=nfet_01v8
spiceprefix=X
}
C {sky130_fd_pr/nfet_01v8.sym} -210 200 0 0 {name=M5
W=4
L=1
nf=1 
mult=1
ad="expr('int((@nf + 1)/2) * @W / @nf * 0.29')"
pd="expr('2*int((@nf + 1)/2) * (@W / @nf + 0.29)')"
as="expr('int((@nf + 2)/2) * @W / @nf * 0.29')"
ps="expr('2*int((@nf + 2)/2) * (@W / @nf + 0.29)')"
nrd="expr('0.29 / @W ')" nrs="expr('0.29 / @W ')"
sa=0 sb=0 sd=0
model=nfet_01v8
spiceprefix=X
}
C {iopin.sym} -450 -220 0 1 {name=p1 lab=vdd
}
C {sky130_fd_pr/res_high_po_0p69.sym} 10 -50 3 0 {name=Rz
L=4.2
model=res_high_po_0p69
spiceprefix=X
mult=1}
C {sky130_fd_pr/cap_mim_m3_1.sym} 120 -50 3 0 {name=Cc model=cap_mim_m3_1 W=22.2 L=22.2 MF=1 spiceprefix=X}
C {iopin.sym} -530 290 0 1 {name=p3 lab=vss}
C {lab_pin.sym} -330 60 0 1 {name=p4 sig_type=std_logic lab=vss}
C {lab_pin.sym} -80 60 0 0 {name=p5 sig_type=std_logic lab=vss}
C {ipin.sym} -420 60 0 0 {name=p2 lab=inn
}
C {ipin.sym} -10 60 0 1 {name=p7 lab=inp}
C {opin.sym} 240 60 0 0 {name=p8 lab=out}
C {lab_pin.sym} 10 -30 0 0 {name=p10 sig_type=std_logic lab=vss}
C {lab_pin.sym} -260 -90 0 0 {name=p9 sig_type=std_logic lab=n1}
C {lab_pin.sym} -60 -50 1 0 {name=p11 sig_type=std_logic lab=o1}
C {lab_pin.sym} -150 120 1 0 {name=p12 sig_type=std_logic lab=tail}
C {lab_pin.sym} 70 -50 1 0 {name=p13 sig_type=std_logic lab=z}
C {sky130_fd_pr/res_xhigh_po_0p35.sym} -470 -10 0 0 {name=Rb
L=18.5
model=res_xhigh_po_0p35
spiceprefix=X
mult=1}
C {lab_pin.sym} -470 90 0 0 {name=p6 sig_type=std_logic lab=ibias}
C {lab_pin.sym} -490 -10 0 0 {name=p14 sig_type=std_logic lab=vss}
