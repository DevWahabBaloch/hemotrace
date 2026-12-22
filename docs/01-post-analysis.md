# Analysis of the source post

Examined 22 December 2026.

## What was observed

**Instagram post** ([DhMnA2ugYep](https://www.instagram.com/p/DhMnA2ugYep/), @vikasingh, 20 December 2026)

- One still image, not a carousel or video, so there is no audio narration.
- The image is a screenshot of an X post with a blue overlay. The caption is the X link plus the overlay text: "Go and build these now that you've got everything opensourced. At least ab mat rona k direction nhi hai. Ye hai direction" (the Hindi/Urdu part: "at least now don't complain there's no direction. This is the direction").
- Creator's intent: a nudge to builders that an open design removes the "what should I build?" excuse.
- About 2.2K likes and 33 comments. **Only 12 comments are visible without logging in**; those were mostly applause ("Crazy", "Best business model", "proud of my fren justin" with 18 likes). No technical discussion was visible.

**Original X post** ([Justin Kim](https://x.com/justinplaygame/status/2134761467333484557))

- "We're open-sourcing Oura Ring, down to its circuit boards. (Editable PCBs + CAD + Assembly + Charging Dock) Fork it, edit it, and make it your own, all directly in your browser. heypcb.ai/ring"
- About 1M views, 6K likes, 6.8K bookmarks. The high bookmark count suggests people saved it to try later (an inference).
- 50.8 s video. 24 frames were sampled across it; **its audio was not heard**.

| Time | Shown |
|---|---|
| 0–5 s | "Aura Ring" title; titanium shell opens to reveal a flex circuit (18.9 mm, 3.28 mm wall, 7.9 mm wide) |
| 7–13 s | Flex unrolled: 33.8 × 6.5 mm, sensors on one face, radio and power on the other, 4 layers, 0.2 mm |
| 15–17 s | Flex bent back into the band |
| 19–21 s | Ring on a hand, "Worn, it reads your pulse" (a render) |
| 23–37 s | Charging case exploded: 13.56 MHz wireless charging, 17 mm coil, USB-C board |
| 39–50 s | Index of 12 pieces, boards, 4 leads, 10 assembly steps |

## What is true versus what the headline suggests

Checked against the [project page](https://heypcb.ai/ring) and [design files page](https://heypcb.ai/ring/designs/aura/ring):

- It is **HeyPCB's own concept**, "Aura Ring", not Oura's design. HeyPCB states it is not affiliated with Oura.
- Their words: **"Not built and not tested.** Coil tuning, antenna matching, optical isolation and battery fit need prototype tests." Fabrication is on hold.
- The release has KiCad boards, STEP models and assembly steps under MIT, with third-party notices. The page lists no firmware or app; [one news report](https://runtimewire.com/article/heypcb-aura-ring-open-source-browser-design) says there is none.
- The flex has 59 fitted parts and 174 vias (84 laser microvias), with 0.0762 mm traces that they say a specialist must verify.

A search aggregator names specific chips (nRF54L15, ADPD4101, BMA530, TMP117, 18 mAh cell). Those were **not verified** against the design files.

## Innovative versus established

| Genuinely notable | Already established |
|---|---|
| A complete, forkable hardware design viewable in a browser | Smart rings; PPG heart-rate and SpO2 sensing |
| Unusually clear explanatory 3D presentation | NFC wireless charging, flex PCBs, BLE |
| AI-assisted board editing (claimed, not tested here) | Open ring designs exist: [Onion Ring](https://github.com/oniondas/Onion-Ring), [SensWear](https://github.com/Sens-Wear/hardware) |

## The science underneath

A ring measures pulse by photoplethysmography: an LED lights the finger, photons scatter through tissue, and a photodiode catches the few that return. Each heartbeat adds blood, which absorbs more, so the light dips. Two colours give a ratio that tracks oxygen saturation.

Where the LED and photodiodes sit decides whether this works, and the design's own authors say optics need prototype tests. **That gap is what this project addresses**: answer part of the optical question by simulation, before anyone pays to fabricate a board.
