# HemoTrace

**Watch light travel through a finger, and design a smart ring's sensor around it.**

A Flutter app that runs a Monte Carlo photon simulation on your own GPU. Drag the LED and photodiodes, turn the ring, change skin tone and oxygen, and see the signal respond.

<img src="docs/media/green.png" width="300" alt="HemoTrace on the iOS simulator: green photon paths inside a finger cross-section">

It was built after an [open smart-ring design](https://heypcb.ai/ring) was published with its optics still untested. It reads the LED and photodiode positions from that design's KiCad board. HemoTrace is independent of HeyPCB and Oura.

> A physics model for design exploration. Not a medical device. It measures nothing about you.

## What it does

- Traces 530, 660 and 940 nm light through skin, fat, bone and two arteries.
- Shows light level, perfusion index, depth and the red/infrared ratio at each photodiode.
- Plots signal and pulse ratio at every position around the finger.
- Re-evaluates skin tone, oxygen and photodiode moves **without retracing**.
- **Aura Ring mode:** the published ring's two LEDs and three photodiodes, at their board positions.

## Numbers

Measured on an Apple M4 Pro (12 CPU cores), finger model, 100 mm path cutoff. CPU figures are the Dart engine compiled ahead of time.

| Light | 1 isolate | 12 isolates | Metal | Metal vs 12 isolates |
|---|---|---|---|---|
| 530 nm | 25,700 /s | 193,000 /s | 4.1 M/s | 21× |
| 660 nm | 30,400 /s | 235,000 /s | 5.4 M/s | 23× |
| 940 nm | 39,700 /s | 294,000 /s | 7.7 M/s | 26× |

The app uses a 200 mm cutoff. On the iOS simulator (same Mac GPU) its header showed 6–7 M/s. No physical phone has been benchmarked.

| Check (MCML manual) | Reference | Test |
|---|---|---|
| Slab diffuse reflectance | 0.09739 | Dart and Metal within 4 standard errors |
| Slab total transmittance | 0.66096 | Dart and Metal within 4 standard errors |
| Semi-infinite reflectance, n = 1.5 | 0.2600 | Dart and Metal within 4 standard errors |

## The published ring

Model predictions for HeyPCB's Aura Ring B.4, averaged over both LEDs and all three photodiodes, as the ring is turned in 15° steps (0° is LEDs facing the palm). Default body; 2 million photons per trace.

| Light | Pulse/steady at 0° | Best | Gain | Light at 0°, fraction of launched |
|---|---|---|---|---|
| 660 nm | 0.26 % | 0.77 % at 315° (0.76 % at 45°) | about 3× | 8.5e-4 |
| 940 nm | 0.64 % | 1.41 % at 45° (1.40 % at 315°) | about 2× | 2.3e-3 |
| 530 nm | 16 % | flat, 15–16 % | none | 1.7e-6 |

In this model, red and infrared depend strongly on how the ring sits relative to the arteries. Green reaches only the skin, and at this LED to photodiode spacing (about 3.8 mm or more) returns about 500× less light than red. These are **untested predictions** from a simplified finger: point LEDs, bare photodiode bodies, no ring window, reflections or leakage, and the ring has not been built.

Every pair and rotation is in [aura-sweep.csv](docs/data/aura-sweep.csv). Reproduce it:

```bash
cd packages/hemotrace_metal && dart run tool/aura.dart aura-sweep.csv
```

To read the optics from a board yourself:

```bash
cd packages/hemotrace && dart run tool/import_kicad.dart path/to/board.kicad_pcb
```

## Run it

Needs Flutter 3.41 or newer. Metal needs an Apple-silicon Mac or an iPhone.

```bash
cd app && flutter run -d macos
```

## Test and reproduce

```bash
cd packages/hemotrace && dart pub get && dart test
```

```bash
cd packages/hemotrace_metal && dart pub get && dart test && dart run tool/benchmark.dart
```

```bash
cd app && flutter test
```

```bash
cd packages/hemotrace && dart compile exe tool/cpu_benchmark.dart -o cpu_benchmark && ./cpu_benchmark
```

## Use the engine

```dart
final run = await MetalEngine().run(
  FingerParams(scattering: scatteringFor(Wavelength.green)), 1000000);
const body = Physiology(melanin: 0.1);
final signal = ppgSignal(run, ExitWindow.photodiode(0.4),
  diastole: absorptionFor(Wavelength.green, body, systole: false),
  systole: absorptionFor(Wavelength.green, body, systole: true));
print(signal.perfusionIndex);
```

`run` records every photon leaving under the ring; analyse it as often as you like.

## Documentation

[Source post](docs/01-post-analysis.md) · [Research](docs/02-research.md) · [Concepts](docs/03-concepts.md) · [Engineering and limitations](docs/04-engineering.md) · [Demo and launch](docs/05-launch.md) · [Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md)

## Licence

[MIT](LICENSE).
