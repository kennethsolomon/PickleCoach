# PickleCoach

An iOS 26 app for learning pickleball, from first game to pro: plain-language rules, technique lessons with animated diagrams, drills, a rules quiz, a score keeper, and an AI coach that runs on-device with Apple Intelligence.

## Tabs

- **Learn**: skill ladder from 2.0 to 5.0+, with a checklist for each level, lessons (with animated diagrams) and drills.
- **Rules**: the 2026 USA Pickleball rules in plain language, with rule numbers, diagrams and quick questions. Searchable.
- **Coach**: chat with Apple's on-device model. Each question is grounded in the app's rules and lessons, and sources are linked under each answer.
- **Practice**: drill library with a round timer, plus a 10-question rules quiz with history.
- **Score**: score keeper for doubles or singles, side-out or rally scoring. Shows the score call, server and receiver, end-change reminders and undo.

## Requirements

- Xcode 26+, [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)
- iPhone on iOS 26 with Apple Intelligence turned on (needed only for the Coach tab)

## Install on your iPhone (free Apple ID)

1. `xcodegen generate && open PickleCoach.xcodeproj`
2. Xcode > Settings > Accounts: add your Apple ID.
3. Select the PickleCoach target > Signing & Capabilities > Team: pick your Personal Team. If the bundle ID is already taken, change it.
4. Connect your iPhone, turn on Developer Mode (Settings > Privacy & Security), select the phone as the run destination, and press Run.
5. The first time, trust the developer on the phone: Settings > General > VPN & Device Management.

With a free account, the app expires after 7 days. Run it from Xcode again to reinstall it. Your progress data is kept.

## Development

- Content lives in `PickleCoach/Resources/Content/*.json` (rules, levels, lessons, drills, quiz).
- Animated diagrams are defined in code: `PickleCoach/Diagrams/DiagramLibrary.swift` (scenes) and `Poses.swift` (stick-figure poses).
- Tests: `xcodebuild -project PickleCoach.xcodeproj -scheme PickleCoach -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' test`

The rules text is paraphrased from the 2026 USA Pickleball Official Rulebook (usapickleball.org). The official rulebook is the authority.
