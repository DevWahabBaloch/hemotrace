# Research report

Done 22 December 2026. **Depth** says how far each item was checked: `read` = the page was opened; `search` = seen only in search-result summaries. Treat `search` rows as leads. "n/c" = not checked.

## Rings and open wearables

| Item | What and how | Licence | Limits / opening | Flutter? | Depth |
|---|---|---|---|---|---|
| [HeyPCB Aura Ring](https://heypcb.ai/ring) | Ring + dock design, KiCad + STEP | MIT | Not built or tested; no firmware | No | read |
| [Onion Ring](https://github.com/oniondas/Onion-Ring) | nRF54LM20B ring, Zephyr firmware, sims | CERN-OHL-P / MIT | Verified in simulation only; not built | No (web app) | read |
| [OpenRing (τ-Ring)](https://github.com/thuhci/OpenRing) | Android companion for a research ring | MIT | Android only; vendor AAR | No | read |
| [SensWear](https://github.com/Sens-Wear/hardware) | Modular ring platform, Altium | MIT | Hardware only | No | read |
| [smart-ring-digital-twin](https://github.com/w1ne/smart-ring-digital-twin) | Simulated nRF54L15 ring firmware | none found | Simulated sensors | No | read |
| [open-ring](https://github.com/stawiski/open-ring) | Ring with haptics and induction charging | n/c | No PPG | No | search |
| [smart-ring (nRF52832)](https://github.com/josearruticuanda/smart-ring) | Flex PCB, AFE4404, on-device HRV | n/c | Single prototype | No | search |
| [τ-Ring paper](https://arxiv.org/pdf/2508.00778) | Research ring platform | paper | Needs the hardware | No | search |
| [Ring dataset and toolkit](https://arxiv.org/pdf/2505.04172) | Ring physiology data | paper | Analysis, not design | No | search |
| [Gadgetbridge](https://gadgetbridge.org/blog/) | Cloud-free wearable companion | AGPL | Android; device support, not design | No | search |

## Light transport and ring optics

| Item | What and how | Licence | Limits / opening | Flutter? | Depth |
|---|---|---|---|---|---|
| [MCML manual](https://www.its.caltech.edu/~coil/mcr5/Mcman.pdf) | Layered-slab Monte Carlo; reference values | n/c | Planar layers, CPU. **Used to validate us** | No | read (tables) |
| [MCX](https://github.com/fangq/mcx) | Voxel Monte Carlo on CUDA/OpenCL | GPL (n/c) | Desktop | No | search |
| [MCX Cloud](https://www.biorxiv.org/content/10.1101/2021.06.28.450034v1.full) | Browser front end to cloud GPUs | n/c | Computes on a server | No | search |
| [µMCX](https://github.com/fangq/umcx) | Compact voxel Monte Carlo | n/c | Desktop | No | search |
| [tissuemc](https://github.com/Raghava-Dwivedi/tissuemc) | MCML-equivalent, C++/CUDA | n/c | NVIDIA | No | search |
| [mcml-gpu](https://github.com/saqibkh/mcml-gpu) | CUDA MCML; README reports 84.8× speedup | n/c | NVIDIA | No | search |
| [MCCL](https://www.spiedigitallibrary.org/journals/journal-of-biomedical-optics/volume-27/issue-08/083005/MCCL--an-open-source-software-application-for-Monte-Carlo/10.1117/1.JBO.27.8.083005.full) | Research Monte Carlo library | open | Desktop | No | search |
| [TOPAS on Apple silicon](https://iopscience.iop.org/article/10.1088/1361-6560/aeb84f) | Metal ray-traced optical photons | n/c | Radiation detectors, macOS | No | search |
| [Rotation-robust ring PPG](https://www.mdpi.com/1424-8220/25/20/6326) | Monte Carlo + bench for LED/PD angles | paper | Offline study, not a tool | No | search |
| [Reflective ring oximeter](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC10377640/) | 3-D finger Monte Carlo, mirrored band | paper | One design | No | search |
| [Multi-detector ring](https://www.mdpi.com/1424-8220/14/9/17586) | Source/detector placement study | paper | One design | No | search |
| [Melanin and finger PPG](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC10999454/) | Monte Carlo across skin tones | paper | Offline | No | search |
| [Verification methods](https://nanophotonics.spiedigitallibrary.org/journals/journal-of-biomedical-optics/volume-27/issue-08/083018/Two-step-verification-method-for-Monte-Carlo-codes-in-biomedical/10.1117/1.JBO.27.8.083018.full) | How to verify Monte Carlo codes | paper | — | — | search |
| [FDA pulse-oximeter draft](https://www.fda.gov/news-events/press-announcements/fda-proposes-updated-recommendations-help-improve-performance-pulse-oximeters-across-skin-tones) | Skin-tone performance guidance (Jan 2025) | — | Medical devices only | — | search |

## Signal processing

| Item | What | Licence | Flutter? | Depth |
|---|---|---|---|---|
| [flutter_ppg](https://pub.dev/packages/flutter_ppg) | Camera PPG, HR/HRV | MIT | Yes | search |
| [scppg](https://pub.dev/documentation/scppg/latest/) | Camera heart rate | MIT | Yes | search |
| [pyPPG](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC11003363/) | PPG analysis toolbox | n/c | No | search |
| [PPG pipeline (UCI)](https://futurehealth.uci.edu/wp-content/uploads/2023/12/End-to-End-PPG-Processing-Pipeline-for-Wearables-From-Quality-Assessment-and-Motion-Artifacts-Removal-to-HRHRV-Feature-Extraction.pdf) | Quality and motion artefacts | paper | No | search |
| [GalaxyPPG](https://ic.kaist.ac.kr/publications/papers/park2025galaxyppg.pdf) | Smartwatch PPG dataset | n/c | No | search |

## Tools and Flutter ecosystem

| Item | What and note | Depth |
|---|---|---|
| [Flutter GPU compute issue](https://github.com/flutter/flutter/issues/188474) | Compute not reachable from Dart at the 3 October 2026 audit. API docs already list compute classes, so re-check | read |
| [flutter_scene](https://pub.dev/packages/flutter_scene) | 3D on Flutter GPU; experimental | search |
| [flutter_gaussian_splatter](https://pub.dev/packages/flutter_gaussian_splatter) | Splat viewer, MIT, preview | search |
| [apple_spatial_capture](https://pub.dev/packages/apple_spatial_capture) | Capture and on-device splat training | search |
| [Kikakuka](https://github.com/buganini/Kikakuka) | Bends KiCad flex in FreeCAD | search |
| [KiLeidoscope](https://forum.kicad.info/t/kileidoscope-open-source-real-time-interactive-kicad-to-blender-bridge-flex-pcb-ims-pcb-support/71755) | KiCad to Blender, flex beta | search |
| [inspectAR](https://www.cadence.com/en_US/home/resources/datasheets/inspectar-augmented-reality-electronics-platform-ds.html) | Commercial AR PCB overlay | search |
| [Pocket Schlieren](https://arxiv.org/pdf/2404.16060) | Android airflow visualiser | search |
| [vidmag](https://pypi.org/project/vidmag/) | GPU motion magnification, non-commercial | search |
| [Live-Video-Magnification](https://github.com/tschnz/Live-Video-Magnification) | Desktop real-time magnification | search |
| [MilliSonic](https://arxiv.org/pdf/1901.06601) | Acoustic tracking on phones | search |
| [Sniffle](https://github.com/nccgroup/sniffle) | BLE sniffer | search |

## Where the opening is

The searches found desktop and cloud Monte Carlo tools and one-off ring optics papers. They found **no** interactive photon simulator running on a phone, and none for Flutter. That is "not found", not proof that none exists: do a targeted check of the App Store and pub.dev again before claiming "first" anywhere.

Not covered: Product Hunt, Reddit and conference proceedings were not searched directly, and licences marked n/c need checking before any code is borrowed. No code from the projects above is used.
