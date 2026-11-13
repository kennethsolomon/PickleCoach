# SPEC: PickleCoach, "The Rally"

GOAL:    The viewer wants the app: "this finally explains pickleball, and it's fun."
OUTPUT:  HyperFrames, 1080 x 1920, 30 fps
TIME:    30 s x 30 = 900 frames. VO: Kokoro af_heart, assets/vo (tools/make_vo.py), 22.4 s of speech; shot windows are retimed to the VO at build. Music at ~120 BPM if a track is available (15 frames per beat); cuts land on paddle pops.

LOOK:    Medium is the app's own court diagram: a flat painted hard court, top-down.
         Ground: court blue #2661A0, with kitchen bands #3D80BD and 2-inch-scale white lines (14 px at 1080 wide).
         Surround: deep green #134634 with 2% noise. No gradients except the logo's own.
         Ink: white #FFFFFF on court, #0F2A20 on white cards.
         Accent: optic yellow #DDF93A, only on the ball and one key word per shot.
         Paddle orange #F08A1C appears only as the paddle and the "Coach" half of the wordmark.
         Display type: Nunito 900, 132 px, tracking -2%, max 5 words per line.
         Body/captions: Nunito 800, 54 px.
         Product: real simulator screens (1320 x 2868) on white cards with 44 px radius; shadow 0 18 px 40 px rgba(0,0,0,.35).
         REVISED: features play inside a flat, straight-on iPhone (no tilt), 568 x 1201 at y 320, with one punch-in (1.4–1.45x) per scene.
         Safe zones: words and product between y 168 and 1330; below 1330 only court texture; no text in the right 120 px rail.

OBJECTS: Ball: optic-yellow sphere, 64 px, 7 darker holes, contact shadow 0.35. It grows to 220 px as it flies toward camera.
         Paddle: the logo paddle (orange face, dark grip).
         Court: real proportions, net drawn as a white band with posts.
         Phone screens: real captures only.

MOTION:  enter = back.out(1.4), 12 frames · move = power3.inOut, 15 frames · exit = power2.in, 9 frames
         Ball flight: linear x/y with a parabolic arc (sine.inOut on y), 12–18 frames per flight. 4-frame squash on every bounce.
         Springs damping 0.5 on scale only. Staggers 4 frames. Every title lands, then holds still.

SHOTS:
 1  f0–66     HOOK. Frame 0: top-down court and the line "New to pickleball?" already on screen. A serve flies at camera, grows 64→220 px and POPS into the lens (white flash, 3 f).
              VO: "New to pickleball?"  SFX: pop at f54.
 2  f66–150   TENSION. The ball ping-pongs across the court. Each bounce stamps a question: "Kitchen?" · "Two bounces?" · "Was that OUT?" (yellow).
              VO: "Everyone's yelling 'kitchen!', and you're just... nodding along."  SFX: pop on each bounce.
 3  f150–225  REVEAL. The ball drops into the net band, which morphs into the logo mark (scale 0→1, back.out), then the wordmark wipes in.
              VO: "Meet PickleCoach."
 4  f225–345  RULES. A white card rises with the real rule screen (03). Push 1.8x into the "Volley & the Kitchen" animation (real recording), then cut to the Listen bar playing with its highlighted paragraph (04).
              Label: "Every rule. Read out loud."  VO: "Every rule, in plain English. Hit listen, and it reads them to you."
 5  f345–450  COACH. The ball lobs over into the Coach screen. The question bubble pops in, then the answer bubbles stack in 4-frame staggers (11). Isolate the answer at 1.6x with the source chips.
              Label: "Ask the AI coach." Sub-label: "On-device. Private."  VO: "Not sure about a call? Just ask. The coach answers, right on your iPhone."
 6  f450–570  LEARN. A dink arc carries into the real Dink lesson animation (05, recording), full width at 1.7x. Then the step list ticks 1→3.
              Label: "Animated lessons"  VO: "See how the dink, the drop, and the split step actually work."
 7  f570–675  DRILLS. The drill court setup (07) with its real animation. The timer card (08) counts 2:30→2:27.
              Label: "Drill it."  VO: "Then drill it, with a timer."
 8  f675–765  SCORE. The real score screen (09): "0-2-2" slams in number by number. Flash: quiz screen (12) for 12 frames.
              Label: "No more score fights."  VO: "And no more arguing about the score."
 9  f765–900  END CARD. The ball smashes onto the paddle mark. The logo lands centre at 28% of frame width, the wordmark wipes in, then the tagline "From first serve to pro." and "Rules · Technique · On-device AI coach". Holds 1.8 s.
              VO: "PickleCoach. From first serve to pro."

BANNED:  dark navy void; glow/neon/lens flares; purple/blue gradients, glass cards; cream paper + serif;
         everything centred and fading up at once; text moving while being read; three feature cards in a row;
         a title over a dimmed screenshot; logo docked in a corner; tilted 3D phone mockups;
         an invented UI (every screen is a real capture); typing into a prompt box as the opener.

CAPTIONS (the person's requirement: "make sure caption is readable and on screen"):
         Every VO word is captioned, 2–4 words per group, Nunito 900 at 64 px, white on a #0F2A20 box at 88% opacity, 18 px radius.
         The active word is optic yellow. The baseline sits at y 1240, centred, max width 900 px, always inside the 168–1330 safe band.
         Never under the right-hand rail, never overlapping a shot label or the product's key text. Every group holds ≥ 0.5 s.

QA:      every caption group fully inside the frame and safe band, with contrast ≥ 7:1, checked at its midpoint
         f0 (hook readable, not black) · f54 (ball pop) · f120 (question stamps) · f200 (logo) · f300 (rule animation legible ≥28 px)
         f420 (coach answer readable) · f520 (dink animation) · f640 (timer) · f720 (score) · f880 (end card held, centred)
