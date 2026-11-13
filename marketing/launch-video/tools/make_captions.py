#!/usr/bin/env python3
"""Write compositions/captions.html from the VO word timings.

Usage: python3 tools/make_captions.py <dir with vo1.json..vo9.json from `hyperframes transcribe`>
Each script word is matched to a transcribed word by position; "Pickle" + "Coach" merge into one.
"""

import html
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# (VO start in film seconds, script words, group sizes)
LINES = [
    (0.3, "New to pickleball?", [3]),
    (2.5, "Everyone's yelling \"kitchen!\", and you're just... nodding along.", [2, 1, 2, 3]),
    (6.9, "Meet PickleCoach.", [2]),
    (8.6, "Every rule, in plain English. Hit listen, and it reads them to you.", [2, 3, 2, 3, 3]),
    (13.2, "Not sure about a call? Just ask. The coach answers, right on your iPhone.", [3, 2, 2, 3, 4]),
    (18.2, "See how the dink, the drop, and the split step actually work.", [4, 2, 4, 2]),
    (22.0, "Then drill it, with a timer.", [3, 3]),
    (24.15, "And no more arguing about the score.", [4, 3]),
    (26.9, "PickleCoach. From first serve to pro.", [1, 3, 2]),
]
TAIL = 0.35
MIN_HOLD = 0.5


def timed_words(path: Path, script: list[str]) -> list[tuple[str, float, float]]:
    raw = json.loads(path.read_text())
    merged = []
    for w in raw:
        if merged and merged[-1]["text"].lower().startswith("pickle") and merged[-1]["text"].lower() == "pickle" \
                and w["text"].lower().startswith("coach"):
            merged[-1] = {"text": "PickleCoach", "start": merged[-1]["start"], "end": w["end"]}
        else:
            merged.append(dict(w))
    if len(merged) != len(script):
        sys.exit(f"{path.name}: {len(merged)} transcribed words vs {len(script)} script words: "
                 f"{[w['text'] for w in merged]} / {script}")
    return [(s, w["start"], w["end"]) for s, w in zip(script, merged)]


def main():
    src = Path(sys.argv[1])
    groups = []
    for n, (offset, text, sizes) in enumerate(LINES, start=1):
        script = text.split()
        if sum(sizes) != len(script):
            sys.exit(f"Line {n}: group sizes {sizes} do not cover {len(script)} words")
        words = [(s, offset + a, offset + b) for s, a, b in timed_words(src / f"vo{n}.json", script)]
        i = 0
        for size in sizes:
            groups.append(words[i:i + size])
            i += size

    blocks, script = [], []
    for g, words in enumerate(groups):
        start = round(words[0][1] - 0.05, 3)
        nxt = groups[g + 1][0][1] - 0.05 if g + 1 < len(groups) else 30.0
        end = min(nxt, words[-1][2] + TAIL)
        end = round(max(end, min(nxt, start + MIN_HOLD)), 3)
        spans = " ".join(f'<span id="cap-g{g}-w{k}" class="cap-word">{html.escape(w[0])}</span>'
                         for k, w in enumerate(words))
        blocks.append(f'    <div id="cap-g{g}" class="cap-group"><span class="cap-box">{spans}</span></div>')
        script.append(f"    group({g}, {start}, {end}, {json.dumps([round(w[1], 3) for w in words])});")

    out = f"""<template>
  <style>
    #root {{ position: absolute; inset: 0; font-family: "Nunito", sans-serif; pointer-events: none; }}
    .cap-group {{ position: absolute; left: 0; right: 40px; top: 1168px; text-align: center; opacity: 0; visibility: hidden; overflow: visible; }}
    .cap-box {{ display: inline-block; max-width: 900px; padding: 12px 30px 18px; border-radius: 18px; background: rgba(15, 42, 32, 0.88); color: #fff; font-weight: 900; font-size: 64px; line-height: 1.1; letter-spacing: -0.01em; white-space: nowrap; }}
    .cap-word {{ color: #fff; }}
  </style>
  <div id="root" data-composition-id="captions" data-width="1080" data-height="1920">
{chr(10).join(blocks)}
  </div>
  <script>
    const tl = gsap.timeline({{ paused: true }});
    // One group on screen at a time; the word being spoken turns optic yellow.
    function group(g, start, end, wordStarts) {{
      const el = "#cap-g" + g;
      tl.set(el, {{ visibility: "visible" }}, start);
      tl.fromTo(el, {{ opacity: 0, y: 14 }}, {{ opacity: 1, y: 0, duration: 0.12, ease: "power2.out" }}, start);
      wordStarts.forEach((t, k) => {{
        const w = "#cap-g" + g + "-w" + k;
        tl.set(w, {{ color: "#FFFFFF" }}, 0);
        tl.set(w, {{ color: "#DDF93A" }}, t);
        if (k + 1 < wordStarts.length) tl.set(w, {{ color: "#FFFFFF" }}, wordStarts[k + 1]);
      }});
      tl.to(el, {{ opacity: 0, duration: 0.1, ease: "power2.in" }}, end - 0.1);
      tl.set(el, {{ opacity: 0, visibility: "hidden" }}, end);
    }}
{chr(10).join(script)}
    window.__timelines["captions"] = tl;
  </script>
</template>
"""
    (ROOT / "compositions/captions.html").write_text(out)
    print(f"Wrote {len(groups)} caption groups")


if __name__ == "__main__":
    main()
