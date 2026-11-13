#!/usr/bin/env python3
"""Write the five feature scenes: a flat iPhone playing the real app recording, with one punch-in each.

Usage: python3 tools/make_phone_scenes.py   (clips come from assets/phone/*.mp4)
"""

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

BALL = """<svg viewBox="0 0 64 64">
        <defs>
          <radialGradient id="{p}-ballg" cx="0.38" cy="0.35" r="0.75">
            <stop offset="0" stop-color="#F4FF8A" /><stop offset="0.55" stop-color="#DDF93A" /><stop offset="1" stop-color="#B7D21F" />
          </radialGradient>
        </defs>
        <circle cx="32" cy="32" r="30" fill="url(#{p}-ballg)" />
        <g fill="#9DB61A"><circle cx="32" cy="14" r="3.2" /><circle cx="18" cy="24" r="3.2" /><circle cx="46" cy="24" r="3.2" /><circle cx="32" cy="32" r="3.2" /><circle cx="20" cy="42" r="3.2" /><circle cx="44" cy="42" r="3.2" /><circle cx="32" cy="50" r="3.2" /></g>
      </svg>"""

# id, duration, label html, punch (time, scale, origin), extra markup, extra css, extra script
SCENES = [
    ("rules", 4.6, 'Rules, read <span class="acc">aloud.</span>', (1.8, 1.42, "50% 22%"), "", "", ""),
    ("coach", 5.0, 'Ask the <span class="acc">AI coach.</span>', (1.75, 1.45, "50% 20%"),
     """<div id="coach-sub"><span>On-device. Private.</span></div>
    <div id="coach-ball" data-layout-ignore>
      """ + BALL.format(p="coach") + """
    </div>""",
     """#coach-sub { position: absolute; left: 0; right: 120px; top: 1040px; text-align: center; opacity: 0; }
    #coach-sub span { display: inline-block; padding: 10px 30px 14px; border-radius: 999px; background: #0f2a20; color: #fff; font-weight: 800; font-size: 54px; line-height: 1.1; white-space: nowrap; box-shadow: 0 18px 40px rgba(0, 0, 0, 0.35); }
    #coach-ball { position: absolute; left: 0; top: 0; width: 64px; height: 64px; }
    #coach-ball svg { display: block; width: 64px; height: 64px; }""",
     """// A lob drops onto the phone just as the question is asked.
    tl.set("#coach-ball", { xPercent: -50, yPercent: -50, x: 160, y: 1500, scale: 1, opacity: 1 }, 0);
    tl.to("#coach-ball", { x: 700, y: 470, duration: 0.6, ease: "none" }, 0.02);
    tl.to("#coach-ball", { scale: 2.6, duration: 0.3, ease: "sine.out" }, 0.02);
    tl.to("#coach-ball", { scale: 1, duration: 0.3, ease: "sine.in" }, 0.32);
    tl.set("#coach-ball", { opacity: 0 }, 0.62);
    // "right on your iPhone"
    tl.fromTo("#coach-sub", { opacity: 0, scale: 0.7 }, { opacity: 1, scale: 1, duration: 0.4, ease: "back.out(1.4)" }, 3.05);
    tl.to("#coach-sub", { y: -120, opacity: 0, duration: 0.3, ease: "power2.in" }, 4.65);"""),
    ("learn", 3.8, 'Animated <span class="acc">lessons.</span>', (0.7, 1.4, "50% 36%"), "", "", ""),
    ("drills", 2.2, 'Drill <span class="acc">it.</span>', (1.0, 1.45, "50% 30%"), "", "", ""),
    ("score", 2.4, 'Score, <span class="acc">settled.</span>', (1.05, 1.45, "50% 17%"), "", "", ""),
]

PHONE_CSS = """
    .{p}-label {{ position: absolute; left: 0; right: 120px; top: 178px; text-align: center; color: #fff; font-weight: 900; font-size: 88px; line-height: 1.05; letter-spacing: -0.02em; white-space: nowrap; text-shadow: 0 6px 0 rgba(15, 42, 32, 0.35); }}
    .{p}-label .acc {{ color: #ddf93a; }}
    #{p}-phone {{ position: absolute; left: 256px; top: 320px; width: 568px; height: 1201px; }}
    #{p}-body {{ position: absolute; inset: 0; border-radius: 96px; background: #1b1d20; border: 3px solid #5b6066; box-shadow: 0 30px 60px rgba(0, 0, 0, 0.45), inset 0 0 0 2px #0b0c0d; }}
    #{p}-screen {{ position: absolute; left: 11px; top: 11px; width: 540px; height: 1173px; border-radius: 82px; overflow: hidden; background: #fff; }}
    #{p}-screen video {{ display: block; width: 540px; height: 1173px; object-fit: cover; }}
    .{p}-btn {{ position: absolute; width: 6px; border-radius: 3px; background: #4a4e53; }}
"""


def scene(p, dur, label, punch, extra, extra_css, extra_js):
    t, scale, origin = punch
    exit_at = round(dur - 0.32, 2)
    return f"""<template>
  <style>
    #root {{ position: absolute; inset: 0; font-family: "Nunito", sans-serif; }}{PHONE_CSS.format(p=p)}    {extra_css}
  </style>
  <div id="root" data-composition-id="{p}" data-width="1080" data-height="1920">
    <div id="{p}-label" class="{p}-label">{label}</div>
    <div id="{p}-phone" data-layout-allow-overflow>
      <div class="{p}-btn" style="left: -7px; top: 200px; height: 60px"></div>
      <div class="{p}-btn" style="left: -7px; top: 290px; height: 100px"></div>
      <div class="{p}-btn" style="left: -7px; top: 410px; height: 100px"></div>
      <div class="{p}-btn" style="left: 569px; top: 300px; height: 150px"></div>
      <div id="{p}-body"></div>
      <div id="{p}-screen">
        <video id="{p}-rec" class="clip" src="assets/phone/{p}.mp4" data-start="0" data-duration="{dur}" data-track-index="0" muted playsinline></video>
      </div>
    </div>
    {extra}
  </div>
  <script>
    const tl = gsap.timeline({{ paused: true }});
    tl.fromTo("#{p}-label", {{ opacity: 0, y: 40 }}, {{ opacity: 1, y: 0, duration: 0.4, ease: "back.out(1.4)" }}, 0.05);
    tl.fromTo("#{p}-phone", {{ y: 1500, rotation: 0 }}, {{ y: 0, duration: 0.5, ease: "back.out(1.2)" }}, 0.0);
    // Punch in on the moment that matters; the label has been read and steps aside.
    tl.fromTo("#{p}-phone", {{ scale: 1, transformOrigin: "{origin}" }}, {{ scale: {scale}, duration: 0.5, ease: "power3.inOut" }}, {t});
    tl.to("#{p}-label", {{ opacity: 0, y: -30, duration: 0.3, ease: "power2.in" }}, {t});
    {extra_js}
    tl.to("#{p}-phone", {{ y: -260, opacity: 0, duration: 0.3, ease: "power2.in" }}, {exit_at});
    window.__timelines["{p}"] = tl;
  </script>
</template>
"""


for args in SCENES:
    (ROOT / f"compositions/{args[0]}.html").write_text(scene(*args))
    print("wrote", args[0])
