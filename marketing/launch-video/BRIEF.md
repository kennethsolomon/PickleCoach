---
workflow: launch
flow: automation
storyboard: yes
message: "Learn pickleball from first serve to pro, with an AI coach in your pocket."
angle: "The Rally: one continuous rally; the ball's flight carries the viewer from feature to feature"
destination: tiktok-reels-shorts
aspect: "9:16"
length: 30s
language: en
audience: recreational players, beginners to intermediate
---

# PickleCoach launch video

## Intent

"The Rally": the whole video is one unbroken rally. Every shot lands on a feature. The app's blue court fills the vertical frame, and the optic-yellow ball's flight carries the viewer from screen to screen. Cuts land on paddle pops. Opens with a serve hitting the camera in the first half-second. Mode: sell, using real app screens.

## Customizations

- Voice-over: Kokoro af_heart (local, free), the same voice as the person's earlier showcases (Sabi, PayFlow). Conversational, relatable-question style. Ava via macOS `say` was rejected as robotic. Burned-in captions.
- Music: upbeat royalty-free bed. If no source is available, ask the person; don't substitute.
- Sound effects: a paddle "pop" on each hit and cut.
- Look: the app's own brand (court blue, deep green, paddle orange, optic yellow, rounded bold type).

## Assets

- Logo: assets/brand/logo-mark.svg (from docs/logo-mark.svg)
- Real screens: assets/screens/*.png (iPhone 17 Pro Max simulator, UI-test tour)
- Real motion: assets/tour-raw.mp4 (simulator recording of the same tour)

## Notes

- Storyboard approved (boards/storyboard.png), on one condition: "make sure caption is readable and on screen". The caption rules are in SPEC.md.
- Music and sound effects come through the HeyGen CLI, which the person is installing. The coach answer is cropped to its correct opening lines.

- Features: Rules, Coach, Learn animations, Drills, Score, plus a quick flash of the quiz.
- End card: logo, "PickleCoach", the line "Rules · Technique · On-device AI coach". No App Store badge.
