"""Generate the PickleCoach launch-video voice-over with Kokoro af_heart (local, free)."""
import sys
from pathlib import Path

import soundfile as sf
from kokoro_onnx import Kokoro

ROOT = Path(__file__).resolve().parent.parent
MODELS = ROOT.parent.parent / "build/kokoro"
OUT = ROOT / "assets/vo"

LINES = [
    "New to pickleball?",
    "Everyone's yelling \"kitchen!\", and you're just... nodding along.",
    "Meet PickleCoach.",
    "Every rule, in plain English. Hit listen, and it reads them to you.",
    "Not sure about a call? Just ask. The coach answers, right on your iPhone.",
    "See how the dink, the drop, and the split step actually work.",
    "Then drill it, with a timer.",
    "And no more arguing about the score.",
    "PickleCoach. From first serve to pro.",
]


# Words Kokoro mispronounces, as IPA. "pickleball" is PIK-uhl-bawl (espeak says PIK-lee-ball).
PRONUNCIATIONS = {
    "pickleball": "pˈɪkəlbˌɔːl",
}


def phonemes(kokoro: Kokoro, text: str) -> str:
    result = kokoro.tokenizer.phonemize(text, "en-us")
    for word, ipa in PRONUNCIATIONS.items():
        default = kokoro.tokenizer.phonemize(word, "en-us")
        result = result.replace(default, ipa)
    return result


def main() -> None:
    for name in ("kokoro-v1.0.onnx", "voices-v1.0.bin"):
        if not (MODELS / name).exists():
            sys.exit(f"Missing Kokoro model file: {MODELS / name}")
    kokoro = Kokoro(str(MODELS / "kokoro-v1.0.onnx"), str(MODELS / "voices-v1.0.bin"))
    OUT.mkdir(parents=True, exist_ok=True)
    for old in OUT.glob("vo-*.wav"):
        old.unlink()
    for i, line in enumerate(LINES, 1):
        samples, sr = kokoro.create(phonemes(kokoro, line), voice="af_heart", speed=1.05, lang="en-us", is_phonemes=True)
        path = OUT / f"vo-{i:02d}.wav"
        sf.write(path, samples, sr)
        print(f"vo-{i:02d} {len(samples) / sr:5.2f}s  {line}")


if __name__ == "__main__":
    main()
