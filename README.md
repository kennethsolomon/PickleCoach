<p align="center">
  <img src="docs/logo.png" alt="PickleCoach" width="600">
</p>

<p align="center">
  Learn pickleball from your first game to pro level: plain-language rules, animated technique lessons, drills, a rules quiz, a score keeper, and an AI coach that runs entirely on your iPhone.
</p>

<p align="center">
  <img alt="iOS 26+" src="https://img.shields.io/badge/iOS-26%2B-000?logo=apple">
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white">
  <img alt="SwiftUI" src="https://img.shields.io/badge/UI-SwiftUI-0A84FF">
  <img alt="Apple Intelligence" src="https://img.shields.io/badge/AI-Apple%20Intelligence%20(on--device)-8E44AD">
</p>

---

<p align="center">
  <img src="docs/screenshots/learn.png" alt="Learn tab" width="230">
  &nbsp;
  <img src="docs/screenshots/two-bounce.png" alt="Two-bounce rule animation" width="230">
  &nbsp;
  <img src="docs/screenshots/dink.png" alt="Dink animation" width="230">
</p>

## Features

| Tab | What it does |
| --- | --- |
| **Learn** | A skill ladder from 2.0 to 5.0+. Each level has a skill checklist that saves your progress, plus lessons and drills. 23 lessons cover grip, ready stance, footwork, serve, return, dink, third-shot drop, volleys, resets, lob and overhead, drives, speed-ups, stacking, spin, erne, poaching, around-the-post and the mental game. |
| **Rules** | 33 topics from the **2026 USA Pickleball Official Rulebook**, explained in plain language with rule numbers. Searchable, with animated diagrams and quick check questions. |
| **Coach** | Chat with Apple Intelligence's on-device model. Each question is matched to the app's rules and lessons, so answers stay grounded and cite their source. Works offline, and nothing leaves the phone. |
| **Practice** | 17 drills sorted by level, with a work/rest round timer. Also a 25-question rules quiz that keeps your score history. |
| **Score** | Score keeper for doubles or singles, with side-out or rally scoring and games to 11, 15 or 21. Shows the score call (`0-0-2`), who serves and receives from which side, end-change reminders and undo. |

### Animated diagrams

23 animations, drawn in code with SwiftUI `Canvas`, so they're sharp at any size and work offline. They come in three styles:

- **Court view:** serving order, the two-bounce rule, the transition zone, stacking, erne, around-the-post.
- **Side view (stick figures):** ready stance, split step, serve motion, dink, volley, groundstroke, third-shot drop, drive, lob and overhead, kitchen faults.
- **Footwork view:** shuffle and crossover steps, shown as footprints.

Each animation has play/pause, a scrubber and ½× speed. It starts paused when Reduce Motion is on.

Every drill has a **Position & form** section: a setup animation showing where players stand and what to do, plus the matching technique animations.

### Narration (MP3)

- **Narrated animations:** tap the speaker button on any animation to hear it explained. The animation is time-mapped to the voice-over. It slows down slightly, or holds on the key moment, until each explanation finishes, so speech and visuals stay in sync.
- **Listen to rules and lessons:** every rule topic and lesson has a **Listen** button. It plays an audio walkthrough and highlights each point on screen as it's spoken.
- Only one narration plays at a time, and it keeps playing when the silent switch is on.

## Requirements

- Xcode 26+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`
- An iPhone on iOS 26. The **Coach** tab also needs a device that supports Apple Intelligence (iPhone 15 Pro or newer), with Apple Intelligence turned on.

## Install on your iPhone (free Apple ID)

1. Generate and open the project:
   ```sh
   xcodegen generate
   open PickleCoach.xcodeproj
   ```
2. **Xcode > Settings > Accounts**: add your Apple ID.
3. Select the **PickleCoach** target > **Signing & Capabilities** > **Team**: pick your Personal Team. If Xcode says the bundle identifier is taken, change it to something unique.
4. Connect your iPhone, turn on **Developer Mode** (Settings > Privacy & Security), choose the phone as the run destination, and press **Run** (⌘R).
5. The first time, trust the developer on the phone: **Settings > General > VPN & Device Management**.

> With a free account, the app expires after 7 days. Press Run again to reinstall it. Your progress is kept.

## Project structure

```
PickleCoach/
├── App/              App entry, tab layout, shared state
├── Models/           Content models, JSON loader, SwiftData progress models
├── Resources/
│   └── Content/      rules.json, levels.json, lessons.json, drills.json, quiz.json
├── Diagrams/         Keyframe animation engine, renderer, poses, diagram library
├── Search/           Keyword index (BM25 + lemmatization) used to ground the AI coach
├── Score/            Pure score engine (side-out and rally scoring)
└── Features/         Learn, Rules, Coach, Practice, Score screens
PickleCoachTests/     Score engine, content integrity and search tests
```

### How the coach works

Apple's on-device model is small (about 3B parameters), and it doesn't reliably know pickleball rules on its own. For each question, the app:

1. Searches its own rules and lessons for the 3 best matches.
2. Sends those excerpts to the model along with the question, using `FoundationModels`.
3. Streams the answer back and shows the matched sources as links to the full rule or lesson.

If the conversation gets too long for the model's context window, the app starts a fresh session and tells you.

## Development

Run the tests:

```sh
xcodebuild -project PickleCoach.xcodeproj -scheme PickleCoach \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' test
```

- **Edit content:** change the JSON in `PickleCoach/Resources/Content/`. The content tests check that every reference resolves (diagrams, drills, levels, quiz answers).
- **Add an animation:** add a `Diagram` to `DiagramLibrary.swift`, then reference its `id` from a lesson's `diagrams` or a rule's `diagram`.
- **Regenerate narration** after changing captions, rules or lessons (a test fails if the audio is out of date). It uses the free, local [Kokoro](https://github.com/thewh1teagle/kokoro-onnx) neural voice and `ffmpeg`. Setup steps are at the top of the script. Clips are cached in `build/narration-cache`, so re-runs are fast.
  ```sh
  build/tts-venv/bin/python scripts/generate_narration.py --voice af_heart
  ```
- **Change the logo:** edit `docs/logo-mark.svg`, then regenerate the icon:
  ```sh
  rsvg-convert -w 1024 -h 1024 docs/logo-mark.svg \
    -o PickleCoach/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png
  ```

## Disclaimer

The rules are paraphrased from the [2026 USA Pickleball Official Rulebook](https://usapickleball.org/docs/rules/USAP-Official-Rulebook.pdf). The official rulebook is the authority. PickleCoach is not affiliated with USA Pickleball.
