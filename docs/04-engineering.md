# Engineering specification

## Vision and requirements

Let someone designing a ring's optical sensor see where light goes and compare sensor placements, interactively, on the device in their hand.

| Functional (done) | Non-functional (target → measured) |
|---|---|
| Trace 530/660/940 nm light from one LED | Agree with published references → within 4 standard errors |
| Move LED, photodiodes, whole ring | Photodiode and body sliders need no retrace → by design |
| Read light level, perfusion index, depth, red/IR ratio | Interactive on Apple GPU → 4–8 M photons/s on M4 Pro |
| Placement curve over every angle | No network, no accounts, no data collected |

## Architecture

```mermaid
flowchart LR
  UI[Flutter UI<br/>CustomPainter] --> Lab[Lab<br/>ChangeNotifier]
  Lab --> Tracer{Tracer}
  Tracer -->|iOS, macOS| Metal[hemotrace_metal<br/>FFI → ObjC → MSL]
  Tracer -->|elsewhere| CPU[hemotrace<br/>Dart isolates]
  Metal --> Rec[(photon records)]
  CPU --> Rec
  Rec --> Analysis[absorption, sweep] --> Lab
  Lab --> Trails[sample paths<br/>Dart isolate] --> UI
```

```
app/                       Flutter instrument (lib/src: lab, tracer, finger_view, panels, theme)
packages/hemotrace/        pure Dart: geometry, params, cpu_engine, analysis, sweep, trails, optics, rng
packages/hemotrace_metal/  Metal kernel (MSL), ObjC host, build hook, Dart FFI
docs/                      this documentation
```

## The core idea: simulate scattering once, apply absorption later

Photons are traced with **no absorption**, and each one that leaves the skin under the ring stores the distance it travelled in each of five tissues, plus its exit angle (8 floats). Then for any absorption coefficients:

```
I = (scale / N) · Σ exp(−Σᵢ µa,ᵢ · Lᵢ)
```

This is the standard "white Monte Carlo" reweighting. Skin tone, oxygen and pulse are just different µa, so they apply in milliseconds, and a photodiode is just a filter on exit angle. Scattering or LED position changes need a new trace.

## Transport

- Free path: `τ = −ln ξ`, consumed at µs of each region crossed.
- Scattering angle: Henyey–Greenstein, `cos θ = (1 + g² − ((1−g²)/(1−g+2gξ))²) / 2g`.
- Boundary: analytic ray–cylinder intersection with six circles; unpolarised Fresnel at the skin surface.
- LED: Lambertian emitter in air, refracted into tissue.
- RNG: xoshiro128\*\* seeded per photon, so results do not depend on thread or isolate count.
- Perfusion index: `(I_diastole − I_systole) / I_diastole`. Ratio R: `PI_660 / PI_940`.
- Optical properties: Jacques (2013) and Prahl's haemoglobin table (see `optics.dart`).

## Why these choices

| Choice | Reason |
|---|---|
| Metal through FFI, not Flutter GPU | Compute from Dart was unfinished; this needs atomics and storage buffers |
| Kernel compiled from a Dart string | No `.metallib` packaging; a build hook compiles one `.m` file |
| Separate pure-Dart engine | Reference for testing the GPU, and a fallback |
| `ChangeNotifier`, no state library | One screen, one model |

## Concurrency, memory, errors

- GPU runs are called from a helper isolate; command buffers hold 16,384 photons to stay clear of watchdogs.
- One trace and one path search at a time; overtaken requests are skipped.
- A full view is about 1.2 M photons per colour at 32 bytes per recorded photon, so up to a few tens of MB per colour. Not profiled.
- Kernel compile failures surface as `StateError`; with no usable GPU the app uses the Dart engine.

## Security and privacy

No network access, permissions, storage or personal data. Results must never be presented as a measurement of a person.

## Platforms

| Platform | Engine | State |
|---|---|---|
| macOS (Apple silicon) | Metal | Release build and tests pass |
| iOS 15+ | Metal | Run on the iOS 18.6 simulator. **Not yet run on a physical iPhone** |
| Android | Dart isolates | **Not built or tested**; a Vulkan kernel would be needed for speed |
| Web | — | Not supported (no isolates or FFI) |

Intel Macs are excluded for now: Flutter 3.41.9 fails its universal-binary check under Xcode 27, so the project builds arm64 only.

## Testing and benchmarking

- Both engines against MCML manual Tables 6.1 and 6.2 (van de Hulst; Giovanelli, total reflectance including the 4 % specular).
- GPU against Dart on the finger model at three wavelengths.
- Determinism across isolate counts and GPU batches; sweep against direct windows; app logic and layouts at phone and desktop sizes.
- Benchmark: median of five runs after warm-up. Commands in the README.

## Limitations of the model

1. The finger is a cross-section: bone and arteries are endless cylinders.
2. One anisotropy (g = 0.9) everywhere; no index change between tissues.
3. No ring reflections, light barriers, air gap or direct LED-to-photodiode leakage.
4. No ambient light, electronics noise or motion.
5. The pulse is a change in blood fraction, not moving vessel walls. The waveform shape is drawn, not simulated.
6. The red/IR ratio barely changes with melanin, so **the model does not reproduce the skin-tone bias seen in real oximeters**.
7. At 200 mm path cutoff, far-side readings are up to 1.3 % low (`tool/truncation.dart`).
8. Only the slab transport is checked against published values. **The finger predictions have not been checked against bench measurements.** The R values (about 0.36 at 100 %, 0.73 at 90 %) are near the textbook rule SpO2 ≈ 110 − 25R, which is a plausibility check only.

## KiCad import

`readFootprints` (`kicad.dart`) reads each footprint's reference, value, position and layer. `layoutFromBoard` (`layout.dart`) picks `D*` and `PD*` and bends them into the ring: angle = (x − 10.1) / 11.25 rad, taken from the release's `cad/ring_layout.py`; axial offset = difference in board y. It holds only for parts on the round section of the flex. The Aura release (`Aura-Ring-B.zip`, SHA-256 `caa6909e…4db186c`, MIT) is not copied into this repository; only the five positions are.

The photodiodes sit 3.6 mm along the finger from the LEDs, so both engines take a `detectorOffset`. Each photodiode is its 1.8 × 2.0 mm package body, larger than the sensitive area.

## Roadmap

1. 3D finger with arteries of finite length, ring reflectivity and light barriers.
2. Vulkan kernel for Android.
3. Compare with a bench measurement, or with MCX on the same geometry.
4. Publish `hemotrace` to pub.dev.
