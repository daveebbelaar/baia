"""Generate one short cue on the Mac. No key or API call in the iPhone app."""
import argparse
import getpass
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
    "swing": "[calm and upbeat] Swing. Go!",
    "done": "[warmly] Workout complete. Great work.",
    "rest": "[calmly] Rest. Next up, swing.",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("take", choices=LINES)
    parser.add_argument("--generate", action="store_true", help="spend credits and save MP3")
    args = parser.parse_args()
    output = Path(args.take + ".mp3")
    payload = {"model_id": "eleven_v4", "text": LINES[args.take]}
    print(VOICE, payload)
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
