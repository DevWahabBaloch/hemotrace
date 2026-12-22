# Ten concepts and the choice

## Concepts

| # | Name | Core idea, problem and users | Stack; Flutter's role | Hardest part | Competition | Demo / open source / money |
|---|---|---|---|---|---|---|
| 1 | **HemoTrace** | Trace photons through a finger to place ring optics before fabricating. Hardware and wearable engineers, students | Metal compute via FFI, Dart reference engine; Flutter is the whole instrument | Physics that is provably right | MCX (desktop), papers | Drag an LED, watch light move / SDK / design tool |
| 2 | EchoHand | Ultrasonic gesture tracking with no extra hardware. Accessibility, app developers | AVAudioEngine/AAudio, FMCW DSP in C++/Rust; plugin | Robustness across phones and rooms | MilliSonic, research | Wave above phone / plugin / SDK licence |
| 3 | FlexFold | Parse KiCad in Dart and fold the flex in 3D. PCB designers | Dart parser, custom renderer | Faithful geometry for any board | Kikakuka, KiLeidoscope | Flat board becomes ring / package / niche |
| 4 | HeatSight | See hot air and gas flow (schlieren). Teachers, makers | Camera streams, GPU optical flow | Sensitivity, hand shake | Pocket Schlieren (Android) | Very visual / plugin / small |
| 5 | MicroMotion | Magnify invisible vibration. Maintenance, education | Camera + GPU pyramids | Noise; honest measurement | Many desktop ports | Visual / library / small |
| 6 | RingTwin | Phone acts as the ring over BLE so apps can be built before hardware | Peripheral-mode plugin | Platform BLE limits | LightBlue, BlueSim, twins | Modest / package / small |
| 7 | BoardLens | AR overlay of KiCad nets on a real board | Camera, homography | Registration accuracy | inspectAR | Good / app / moderate |
| 8 | SplatKit | Capture and view Gaussian splats | ARKit, Flutter GPU | Training cost | Two Flutter packages exist | Spectacular but not new |
| 9 | WearDSP | PPG filtering and quality toolkit in Dart | Pure Dart/FFI | Validation data | pyPPG, vital_sqi, flutter_ppg | Weak demo / package / small |
| 10 | Ring companion | Firmware and app for an open ring | Zephyr, BLE | **No hardware to test** | Onion Ring, OpenRing | Cannot be demonstrated |

## Scores

Each criterion 0–10, weighted to 100. These are engineering judgements, not measurements.

| Concept | Tech 20 | Orig 15 | Visual 15 | Recog 15 | Useful 10 | Feasible 10 | Adopt 5 | Money 5 | Career 5 | **Total** |
|---|---|---|---|---|---|---|---|---|---|---|
| HemoTrace | 8 | 8 | 8 | 7 | 7 | 9 | 6 | 5 | 8 | **76.0** |
| EchoHand | 8 | 5 | 8 | 8 | 6 | 5 | 7 | 6 | 8 | **69.0** |
| FlexFold | 6 | 7 | 8 | 7 | 6 | 7 | 6 | 4 | 7 | **66.5** |
| HeatSight | 6 | 5 | 10 | 7 | 5 | 7 | 7 | 4 | 7 | **66.0** |
| MicroMotion | 5 | 4 | 9 | 6 | 6 | 7 | 5 | 4 | 6 | 59.0 |
| SplatKit | 5 | 2 | 9 | 6 | 5 | 5 | 5 | 5 | 6 | 53.5 |
| RingTwin | 4 | 5 | 4 | 5 | 7 | 9 | 5 | 4 | 6 | 52.5 |
| BoardLens | 5 | 3 | 7 | 5 | 7 | 5 | 4 | 6 | 6 | 52.5 |
| WearDSP | 4 | 4 | 3 | 4 | 7 | 9 | 6 | 4 | 6 | 48.5 |
| Ring companion | 3 | 2 | 4 | 4 | 6 | 3 | 4 | 4 | 5 | 36.5 |

## Rejected

SplatKit (already done in Flutter), Ring companion (nothing to test against), WearDSP (no surprise).

## Top three

- **EchoHand** has the most "how?" factor after HemoTrace, but its claim depends on many phones and rooms that could not be tested here.
- **FlexFold** ties directly to the post, but mostly reproduces what desktop CAD tools already approach.
- **HemoTrace** has a correctness standard that anyone can rerun (published reference values), works without special hardware, and answers a question the source design explicitly leaves open.

**Chosen: HemoTrace.**
