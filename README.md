# Two-Stage Miller-Compensated CMOS OTA in SKY130

A 1.8 V operational transconductance amplifier taken from hand calculations to a DRC- and LVS-clean
layout and post-layout simulation, using only open-source tools.

![Schematic](images/schematic.png)
![Layout](images/layout.png)

## Results

Load: 2 pF. Typical corner, 27 °C. Post-layout results include wiring capacitance (C-only extraction).

| Parameter | Target | Schematic | Post-layout | Met? |
|---|---|---|---|---|
| DC gain | ≥ 60 dB | 75.1 dB | 75.1 dB | Yes |
| Unity-gain bandwidth | ≥ 5 MHz | 9.08 MHz | 8.65 MHz | Yes |
| Phase margin | ≥ 60° | 73.0° | 73.0° | Yes |
| Power | < 1 mW | 0.129 mW | 0.129 mW | Yes |
| Output swing | 0.3–1.5 V | 0.19–1.57 V | 0.19–1.57 V | Yes |
| Input common-mode range | 0.6–1.4 V | 0.72–1.24 V | 0.72–1.24 V | **No** |
| Slew rate | not specified | +6.8 / −7.0 V/µs | +6.5 / −6.7 V/µs | – |

- **Input offset (mismatch only):** sigma 6.0 mV over 100 Monte Carlo runs, simulated on the schematic.
- **Layout area:** about 41 µm × 54 µm.

### Post-layout corners

| Condition | Gain | UGB | Phase margin | Power |
|---|---|---|---|---|
| tt, 27 °C | 75.1 dB | 8.65 MHz | 73.0° | 0.129 mW |
| ss, 125 °C | 72.9 dB | 7.43 MHz | 72.8° | 0.145 mW |
| ff, −40 °C | 76.9 dB | 9.89 MHz | 73.8° | 0.117 mW |
| ss, high R and C, 125 °C | 73.4 dB | 6.47 MHz | 75.5° | 0.136 mW |
| ff, low R and C, −40 °C | 76.5 dB | 11.56 MHz | 70.0° | 0.126 mW |

### How the ranges are measured

- **Input range:** the input voltages where gain ≥ 60 dB, UGB ≥ 5 MHz and phase margin ≥ 60° all hold.
- **Output swing:** the output voltages where the gain of −1 configuration keeps a slope error below 0.2 %.

## Design

NMOS input pair with a PMOS mirror load, a PMOS common-source second stage, and Miller compensation
with a nulling resistor. A poly resistor sets the bias current.

| Device | Role | Size (W/L, µm) | Current |
|---|---|---|---|
| M1, M2 | Input pair | 2/1 | 4.7 µA each |
| M3, M4 | Mirror load | 4/1 | 4.7 µA each |
| M5 | Tail source | 4/1 | 9.5 µA |
| M6 | Second stage | 10 × 4/1 | 52 µA |
| M7 | Second-stage sink | 5 × 4/1 | 52 µA |
| M8 | Bias diode | 4/1 | 10.2 µA |
| Rb | Bias resistor | L = 18.5, about 107 kΩ | |
| Rz | Nulling resistor | L = 4.2, about 2.5 kΩ | |
| Cc | Miller capacitor | 22.2 × 22.2, 1 pF | |

- **Sizing:** gm/Id method, using curves simulated from the SKY130 models.
- **M6 is 10 × M4** because it carries about 10 × the current, which keeps the two gate voltages equal
  and avoids a systematic offset.
- **Rz** raises the phase margin from 65.0° (Rz = 1 Ω) to 72.9°, simulated with ideal bias, Rz and Cc.
- **The bottom plate of Cc** connects to the output, away from the sensitive first-stage output.

## Known limits

- **Input range misses the target.** A single NMOS pair cannot cover 0.6–1.4 V from a 1.8 V supply here.
  A complementary NMOS and PMOS input stage would be the next step.
- **Offset is fairly high** because the input pair is small. Halving it needs roughly 4 × the area.
- **The bias current depends on the supply,** because it is set by a resistor. All results are at 1.8 V.
- **Wire resistance is not extracted.**
- **This is a block, not a complete chip.** It has no pads or ESD protection and has not been fabricated.

## Issues solved

- **Resistor design rule:** the PDK generator drew the resistor implants narrower than the 1.27 µm rule.
  Fixed with mask hints and a wider guard ring on Rb.
- **LVS showed 9 devices instead of 11:** Magic 8.3.623 skipped both resistors when extraction ran in the
  same session as DRC. Running them in separate sessions fixed it.
- **UGB fell about 5 % after layout:** about 44 fF of wiring capacitance sits in parallel with Cc.

## Tools

Xschem, ngspice, Magic, Netgen, KLayout and the SKY130A PDK (open_pdks `8afc834`).

## Folders

| Folder | Contents |
|---|---|
| `schematic/` | Xschem schematic |
| `layout/` | Magic cells and the GDS file |
| `netlist/` | Schematic and post-layout netlists |
| `scripts/` | Characterisation, simulation, routing and checking scripts |
| `results/` | LVS report |

The scripts expect the project in `~/ota` and the PDK in `~/.ciel`.

## Note

Simulation, placement and routing scripts were developed with AI assistance.
