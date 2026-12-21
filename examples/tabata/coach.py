"""Generate one short cue on the Mac. No key or API call in the iPhone app."""
import argparse
import getpass
import hashlib
import json
import os
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen

VOICE = "ePEc9tlhrIO7VRkiOlQN"  # Alex - Basketball Coach, Voice Library
LINES = {
    "countdown": "Three... two... one.",
    "plain": "Goblet squat. Go!",
    "go": "[excited] Goblet squat. Go!",
    "gentle": "[gently] Goblet squat. Go!",
    "upbeat": "[calm and upbeat] Goblet squat. Go!",
    "ready": "Get ready.",
    "swing": "[calm and upbeat] Swing. Go!",
    "done": "[warmly] Workout complete. Great work.",
    "rest": "[calmly] Rest. Next up, Goblet squat.",
}


# Tabata looks up audio by the words in Workout.announcement, without tags.
CUES = {
    "countdown": "3, 2, 1",
    "ready": "Get ready. First up, Swing.",
    "rest": "Rest. Next up, Goblet squat.",
    "swing": "Swing. Go!",
    "done": "Workout complete. Great work.",
    **{key: "Goblet squat. Go!" for key in ("plain", "go", "gentle", "upbeat")},
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("take", choices=LINES)
    parser.add_argument("--generate", action="store_true", help="spend credits and save MP3")
    parser.add_argument("--install", type=Path, metavar="APP", help="copy an existing take into the App folder")
    args = parser.parse_args()
    if args.generate and args.install:
        parser.error("Listen before installing. Choose one operation.")
    output = Path(args.take + ".mp3")
    payload = {"model_id": "eleven_v4", "text": LINES[args.take]}
    print(VOICE, payload)
    if args.install:
        if not (args.install / "Workout.swift").exists():
            parser.error("Pass the generated Tabata/App folder.")
        audio = output.read_bytes()
        dest = args.install / "CoachAudio" / "Alex"
        dest.mkdir(parents=True, exist_ok=True)
        name = hashlib.sha256(CUES[args.take].encode()).hexdigest() + ".mp3"
        (dest / name).write_bytes(audio)
        print(f"Installed {output} for {CUES[args.take]}")
        return
    if not args.generate:
        return
    if output.exists():
        raise SystemExit(f"Keep {output} or move it before paying for another take.")
    key = os.getenv("ELEVENLABS_API_KEY") or getpass.getpass("ElevenLabs API key: ")
    request = Request(
        f"https://api.elevenlabs.io/v1/text-to-speech/{VOICE}?output_format=mp3_44100_128",
        data=json.dumps(payload).encode(),
        headers={"xi-api-key": key, "Content-Type": "application/json"},
    )
    try:
        with urlopen(request, timeout=45) as response:
            if response.headers.get_content_type() != "audio/mpeg":
                raise SystemExit("Unexpected response. Check generation history before retrying.")
            audio = response.read()
            print("Characters billed:", response.headers.get("character-cost", "check usage"))
    except HTTPError as error:
        raise SystemExit(f"ElevenLabs returned HTTP {error.code}. Check access and credits.") from None
    with output.open("xb") as file:
        file.write(audio)
    print(output)


if __name__ == "__main__":
    main()
