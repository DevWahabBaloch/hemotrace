# Demonstration, launch and business

## 45-second demo (to record)

`media/raw-capture.mp4` is unedited footage, not this cut. Record on a physical iPhone.

| Seconds | Screen | Caption |
|---|---|---|
| 0–6 | Green light pouring into the finger, photon counter visible | "Every dot is light inside a finger. Traced on this phone." |
| 6–14 | Switch 530 → 660 → 940 nm | "Colour decides how deep it goes." |
| 14–22 | Drag the ring around the finger | "Turn the ring around the finger." (use infrared) |
| 22–30 | Raise melanin on green | "Darker skin: far less green light comes back." |
| 30–38 | Drag a photodiode along the placement curve | "Closer: more signal. Farther: stronger pulse." |
| 38–45 | Test output | "Checked against published reference values." |

A before/after for engineers: `simulate()` in Dart beside the Metal numbers.

## Release strategy

Open source under MIT: `hemotrace` (pure Dart) and `hemotrace_metal` (plugin) as pub.dev packages, the app as the showcase. Before publishing: create the repository, run it on a real iPhone, check the names, and add a changelog per package.

## Draft announcements

Do not post until the iPhone run and video exist. Replace `<link>`.

**Show HN:** *Show HN: Monte Carlo photon simulation of a smart ring, running in a Flutter app*
> An open smart-ring hardware design was published recently; its authors note the optics still need prototype tests. I built a simulator for that question: drag the LED and photodiodes around a finger and watch the signal change. It is a Metal kernel behind Dart FFI, with a pure-Dart reference engine; both reproduce the MCML manual's slab benchmarks. It traces a few million photons per second on an M4 Pro. Limits: 2D cross-section, no bench validation yet. <link>

**LinkedIn**
> I wanted to know whether Flutter could be a scientific instrument, not just a UI. HemoTrace traces millions of photons through a model finger on the GPU and shows how sensor placement changes a smart ring's pulse signal. What was hard: proving the physics, not drawing it. Code and limitations: <link>

**r/FlutterDev:** lead with the engineering: a build hook compiling Objective-C and Metal with no CocoaPods plugin, FFI from a helper isolate, and reweighting so sliders need no retrace.

**X:** "Light inside a finger, traced live by a Flutter app. Drag the sensor, watch the pulse signal change. <video> <link>"

**Product Hunt tagline:** "See inside a smart ring's sensor, on your phone."

## Where to share

Hacker News; r/FlutterDev, r/embedded, r/PrintedCircuitBoard; Flutter forum; Flutter Weekly and Embedded.fm style newsletters; a note to HeyPCB and the Onion Ring author offering to run their geometry (the most likely route to real collaboration); talks at local Flutter meetups, FlutterCon, or a biomedical-optics student session. Check each community's self-promotion rules first. No outreach has been sent.

## Commercial assessment

Honest view: **a portfolio and reputation project first.** Wearable optics teams are few and already have desktop tools. Possible routes, all unvalidated:

- Paid consulting on wearable optics or Flutter GPU/FFI work (most realistic).
- A teaching edition for biomedical courses.
- A design tool for any board, with 3D geometry, only if engineers say they would pay. Ask ten before building it.

Selling it for medical decisions would bring regulatory duties and is not advised.
