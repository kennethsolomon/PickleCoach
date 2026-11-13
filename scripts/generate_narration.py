#!/usr/bin/env python3
"""Generate narration MP3s and the sync manifest for PickleCoach.

Sources:
  - Diagram captions parsed from PickleCoach/Diagrams/DiagramLibrary.swift
  - Rule topics from PickleCoach/Resources/Content/rules.json
  - Lessons from PickleCoach/Resources/Content/lessons.json

Outputs:
  - PickleCoach/Resources/Narration/*.mp3
  - PickleCoach/Resources/Content/narration.json

Uses the Kokoro neural TTS model (kokoro-onnx) and ffmpeg (with libmp3lame). Setup:
  python3 -m venv build/tts-venv && build/tts-venv/bin/pip install kokoro-onnx soundfile
  mkdir -p build/kokoro && cd build/kokoro
  curl -LO https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0/kokoro-v1.0.onnx
  curl -LO https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0/voices-v1.0.bin
Usage:
  build/tts-venv/bin/python scripts/generate_narration.py --voice af_heart
"""

import argparse
import hashlib
import json
import re
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np
from kokoro_onnx import Kokoro

ROOT = Path(__file__).resolve().parent.parent
LIBRARY = ROOT / "PickleCoach/Diagrams/DiagramLibrary.swift"
CONTENT = ROOT / "PickleCoach/Resources/Content"
AUDIO_OUT = ROOT / "PickleCoach/Resources/Narration"
CACHE = ROOT / "build/narration-cache"
MODEL_DIR = ROOT / "build/kokoro"
SAMPLE_RATE = 24000

CAPTION_PAD = 0.35      # silence after each diagram caption
SEGMENT_GAP = 0.55      # silence between topic segments
MAX_STRETCH = 1.5       # animation may slow down to 1/1.5 speed before it holds


def speech_text(text: str) -> str:
    """Rewrite display text so it reads naturally aloud."""
    t = text
    t = t.replace("→", " then ").replace("↔", " to ").replace("…", ".")
    t = re.sub(r"(\d+)\s*[–—]\s*(\d+)", r"\1 to \2", t)
    t = re.sub(r"\b(\d+)-(\d+)-(\d+)\b", r"\1, \2, \3", t)
    t = re.sub(r"\b(\d+)-(\d+)\b", r"\1, \2", t)
    t = re.sub(r"(\d+) x (\d+)", r"\1 by \2", t)
    t = re.sub(r"(\d+(?:\.\d+)?) ?ft\b", r"\1 feet", t)
    t = re.sub(r"(\d+) in\b(?= (?:high|wide|at|or|and)\b|[.,;)])", r"\1 inches", t)
    t = re.sub(r"(\d+) m\b", r"\1 meters", t)
    t = t.replace(" + ", " plus ").replace("½", "half")
    t = t.replace("NVZ", "N V Z").replace("ATP", "A T P").replace("UTR-P", "U T R P").replace("DUPR", "dupper")
    t = re.sub(r"\s+", " ", t).strip()
    return t


def parse_diagrams() -> list[dict]:
    source = LIBRARY.read_text()
    header = re.compile(r'id: "([^"]+)", title: "([^"]*)", duration: ([\d.]+)')
    caption = re.compile(r'Caption\(([\d.]+), ([\d.]+), "((?:[^"\\]|\\.)*)"\)')
    matches = list(header.finditer(source))
    if not matches:
        sys.exit(f"No diagrams found in {LIBRARY}")
    diagrams = []
    for i, m in enumerate(matches):
        end = matches[i + 1].start() if i + 1 < len(matches) else len(source)
        caps = [
            {"start": float(c.group(1)), "end": float(c.group(2)), "text": c.group(3).replace('\\"', '"')}
            for c in caption.finditer(source, m.end(), end)
        ]
        if not caps:
            sys.exit(f"Diagram '{m.group(1)}' has no captions")
        diagrams.append({"id": m.group(1), "title": m.group(2), "duration": float(m.group(3)),
                         "captions": sorted(caps, key=lambda c: c["start"])})
    return diagrams


class Synth:
    def __init__(self, voice: str, speed: float):
        model, voices = MODEL_DIR / "kokoro-v1.0.onnx", MODEL_DIR / "voices-v1.0.bin"
        for f in (model, voices):
            if not f.exists():
                sys.exit(f"Missing Kokoro model file {f}. See the setup steps at the top of this script.")
        self.kokoro = Kokoro(str(model), str(voices))
        if voice not in self.kokoro.get_voices():
            sys.exit(f"Unknown Kokoro voice '{voice}'. Available: {', '.join(sorted(self.kokoro.get_voices()))}")
        self.voice = voice
        self.speed = speed
        CACHE.mkdir(parents=True, exist_ok=True)

    def clip(self, text: str) -> Path:
        spoken = speech_text(text)
        key = hashlib.sha1(f"kokoro|{self.voice}|{self.speed}|{spoken}".encode()).hexdigest()
        path = CACHE / f"{key}.wav"
        if path.exists():
            return path
        audio, rate = self.kokoro.create(spoken, voice=self.voice, speed=self.speed, lang="en-us")
        if rate != SAMPLE_RATE:
            sys.exit(f"Kokoro returned {rate} Hz audio, expected {SAMPLE_RATE} Hz. Text: {spoken}")
        pcm = (np.clip(audio, -1.0, 1.0) * 32767).astype("<i2").tobytes()
        tmp = CACHE / f"{key}.tmp.wav"
        with wave.open(str(tmp), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SAMPLE_RATE)
            w.writeframes(pcm)
        tmp.rename(path)
        return path


class Track:
    """Builds one mono PCM track out of clips and silence."""

    def __init__(self):
        self.frames = bytearray()

    @property
    def seconds(self) -> float:
        return len(self.frames) / 2 / SAMPLE_RATE

    def silence(self, seconds: float):
        self.frames += b"\x00\x00" * max(0, round(seconds * SAMPLE_RATE))

    def append(self, clip: Path) -> float:
        with wave.open(str(clip), "rb") as w:
            if w.getframerate() != SAMPLE_RATE or w.getnchannels() != 1 or w.getsampwidth() != 2:
                sys.exit(f"Unexpected clip format in {clip}: {w.getframerate()} Hz, {w.getnchannels()} ch")
            data = w.readframes(w.getnframes())
        self.frames += data
        return len(data) / 2 / SAMPLE_RATE

    def export_mp3(self, path: Path):
        wav_path = CACHE / (path.stem + ".track.wav")
        with wave.open(str(wav_path), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SAMPLE_RATE)
            w.writeframes(bytes(self.frames))
        result = subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav_path),
             "-codec:a", "libmp3lame", "-b:a", "48k", "-ac", "1", str(path)],
            capture_output=True, text=True)
        if result.returncode != 0:
            sys.exit(f"ffmpeg failed encoding {path.name}: {result.stderr.strip()}")
        wav_path.unlink()


def build_diagram(diagram: dict, synth: Synth) -> dict:
    track = Track()
    spans = []
    cursor = 0.0

    def add_span(a0, a1, t0, t1):
        spans.append({"audioStart": round(a0, 3), "audioEnd": round(a1, 3),
                      "diagramStart": round(t0, 3), "diagramEnd": round(t1, 3)})

    for cap in diagram["captions"]:
        start = max(cap["start"], cursor)
        end = max(cap["end"], start)
        if start > cursor:
            a = track.seconds
            track.silence(start - cursor)
            add_span(a, track.seconds, cursor, start)
        a = track.seconds
        speech = track.append(synth.clip(cap["text"]))
        window = end - start
        length = max(speech + CAPTION_PAD, window)
        track.silence(length - speech)
        if window <= 0:
            add_span(a, a + length, start, end)
        elif length <= window * MAX_STRETCH:
            add_span(a, a + length, start, end)
        else:
            add_span(a, a + window * MAX_STRETCH, start, end)
            add_span(a + window * MAX_STRETCH, a + length, end, end)
        cursor = end
    if cursor < diagram["duration"]:
        a = track.seconds
        track.silence(diagram["duration"] - cursor)
        add_span(a, track.seconds, cursor, diagram["duration"])

    file = f"diagram-{diagram['id']}.mp3"
    track.export_mp3(AUDIO_OUT / file)
    return {"file": file, "duration": round(track.seconds, 3),
            "captions": [c["text"] for c in diagram["captions"]], "spans": spans}


def build_topic(file: str, parts: list[tuple[str, int | None, str]], synth: Synth) -> dict:
    track = Track()
    segments = []
    for kind, index, text in parts:
        start = track.seconds
        track.append(synth.clip(text))
        segments.append({"kind": kind, "index": index, "text": text,
                         "start": round(start, 3), "end": round(track.seconds, 3)})
        track.silence(SEGMENT_GAP)
    track.export_mp3(AUDIO_OUT / file)
    return {"file": file, "duration": round(track.seconds, 3), "segments": segments}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--voice", default="af_heart", help="Kokoro voice id, e.g. af_heart, af_bella, am_michael")
    parser.add_argument("--speed", type=float, default=1.0, help="speaking speed multiplier")
    args = parser.parse_args()

    synth = Synth(args.voice, args.speed)
    AUDIO_OUT.mkdir(parents=True, exist_ok=True)
    for old in AUDIO_OUT.glob("*.mp3"):
        old.unlink()

    manifest = {"voice": args.voice, "diagrams": {}, "topics": {}}

    for diagram in parse_diagrams():
        manifest["diagrams"][diagram["id"]] = build_diagram(diagram, synth)
        print(f"diagram  {diagram['id']}")

    for category in json.loads((CONTENT / "rules.json").read_text()):
        for topic in category["topics"]:
            parts = [("title", None, topic["title"]), ("summary", None, topic["summary"])]
            parts += [("point", i, p) for i, p in enumerate(topic["points"])]
            manifest["topics"][f"rule:{topic['id']}"] = build_topic(f"rule-{topic['id']}.mp3", parts, synth)
            print(f"rule     {topic['id']}")

    for lesson in json.loads((CONTENT / "lessons.json").read_text()):
        parts = [("title", None, lesson["title"]), ("summary", None, lesson["summary"])]
        parts += [("step", i, f"Step {i + 1}. {s}") for i, s in enumerate(lesson["steps"])]
        parts += [("mistake", i, f"Common mistake: {m}") for i, m in enumerate(lesson["mistakes"])]
        manifest["topics"][f"lesson:{lesson['id']}"] = build_topic(f"lesson-{lesson['id']}.mp3", parts, synth)
        print(f"lesson   {lesson['id']}")

    (CONTENT / "narration.json").write_text(json.dumps(manifest, indent=1, ensure_ascii=False) + "\n")
    total = sum(p.stat().st_size for p in AUDIO_OUT.glob("*.mp3"))
    print(f"Wrote {len(list(AUDIO_OUT.glob('*.mp3')))} MP3s ({total / 1_000_000:.1f} MB) with voice '{args.voice}'")


if __name__ == "__main__":
    main()
