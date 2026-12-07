# /// script
# requires-python = ">=3.10"
# dependencies = ["mido>=1.3.3"]
# ///
"""Inspect MIDI program_change messages and optionally persist them as JSON."""

import argparse
import json
from pathlib import Path

import mido

# General MIDI 1 的标准乐器列表 (0-127)
GM_INSTRUMENTS = [
    "Acoustic Grand Piano", "Bright Acoustic Piano", "Electric Grand Piano", "Honky-tonk Piano",
    "Electric Piano 1", "Electric Piano 2", "Harpsichord", "Clavinet", "Celesta", "Glockenspiel",
    "Music Box", "Vibraphone", "Marimba", "Xylophone", "Tubular Bells", "Dulcimer",
    "Drawbar Organ", "Percussive Organ", "Rock Organ", "Church Organ", "Reed Organ", "Accordion",
    "Harmonica", "Tango Accordion", "Acoustic Guitar (nylon)", "Acoustic Guitar (steel)",
    "Electric Guitar (jazz)", "Electric Guitar (clean)", "Electric Guitar (muted)", "Overdriven Guitar",
    "Distortion Guitar", "Guitar Harmonics", "Acoustic Bass", "Electric Bass (finger)",
    "Electric Bass (pick)", "Fretless Bass", "Slap Bass 1", "Slap Bass 2", "Synth Bass 1",
    "Synth Bass 2", "Violin", "Viola", "Cello", "Contrabass", "Tremolo Strings", "Pizzicato Strings",
    "Orchestral Harp", "Timpani", "String Ensemble 1", "String Ensemble 2", "Synth Strings 1",
    "Synth Strings 2", "Choir Aahs", "Voice Oohs", "Synth Choir", "Orchestra Hit", "Trumpet",
    "Trombone", "Tuba", "Muted Trumpet", "French Horn", "Brass Section", "Synth Brass 1",
    "Synth Brass 2", "Soprano Sax", "Alto Sax", "Tenor Sax", "Baritone Sax", "Oboe", "English Horn",
    "Bassoon", "Clarinet", "Piccolo", "Flute", "Recorder", "Pan Flute", "Blown bottle", "Shakuhachi",
    "Whistle", "Ocarina", "Lead 1 (square)", "Lead 2 (sawtooth)", "Lead 3 (calliope)", "Lead 4 (chiff)",
    "Lead 5 (charang)", "Lead 6 (voice)", "Lead 7 (fifths)", "Lead 8 (bass + lead)", "Pad 1 (new age)",
    "Pad 2 (warm)", "Pad 3 (polysynth)", "Pad 4 (choir)", "Pad 5 (bowed)", "Pad 6 (metallic)",
    "Pad 7 (halo)", "Pad 8 (sweep)", "FX 1 (rain)", "FX 2 (soundtrack)", "FX 3 (crystal)",
    "FX 4 (atmosphere)", "FX 5 (brightness)", "FX 6 (goblins)", "FX 7 (echoes)", "FX 8 (sci-fi)",
    "Sitar", "Banjo", "Shamisen", "Koto", "Kalimba", "Bagpipe", "Fiddle", "Shanai",
    "Tinkle Bell", "Agogo", "Steel Drums", "Woodblock", "Taiko Drum", "Melodic Tom", "Synth Drum",
    "Reverse Cymbal", "Guitar Fret Noise", "Breath Noise", "Seashore", "Bird Tweet", "Telephone Ring",
    "Helicopter", "Applause", "Gunshot"
]

def collect_instruments(filepath: str | Path) -> list[dict[str, int | str]]:
    """Collect unique channel/program pairs from a MIDI file."""
    midi_path = Path(filepath)
    if not midi_path.exists():
        raise FileNotFoundError(f"Input MIDI file not found: {midi_path}")

    mid = mido.MidiFile(str(midi_path))
    instruments_found: list[dict[str, int | str]] = []
    seen_records: set[tuple[int, int, str]] = set()

    for track in mid.tracks:
        for msg in track:
            if msg.type != "program_change":
                continue

            channel = msg.channel
            program = msg.program
            if channel == 9:
                instrument_name = "Drum Kit (Percussion)"
            else:
                instrument_name = GM_INSTRUMENTS[program]

            record = (channel, program, instrument_name)
            if record in seen_records:
                continue

            seen_records.add(record)
            instruments_found.append(
                {
                    "channel": channel,
                    "program": program,
                    "instrument_name": instrument_name,
                }
            )

    return instruments_found


def analyze_instruments(filepath: str | Path) -> list[dict[str, int | str]]:
    """Print MIDI instrument assignments and return them as structured data."""
    midi_path = Path(filepath)
    mid = mido.MidiFile(str(midi_path))
    instruments_found = collect_instruments(midi_path)

    print("\n" + "=" * 72)
    print("analyze_instruments.py: scan MIDI program_change messages")
    print(f"- Input file: {midi_path}")
    print(
        f"- File format: type={mid.type}, ticks_per_beat={mid.ticks_per_beat}, tracks={len(mid.tracks)}"
    )
    print("- Channels are 0-15. Program values are 0-127. Channel 9 is percussion.")
    print("=" * 72)
    print(f"\n--- Instruments in {midi_path.name} ---\n")

    for instrument in instruments_found:
        print(
            f"Channel {instrument['channel']:2d} -> Program {instrument['program']:3d}: "
            f"{instrument['instrument_name']}"
        )

    return instruments_found


def write_instruments_json(
    filepath: str | Path,
    json_output_path: str | Path,
) -> Path:
    """Write collected MIDI instrument assignments to a JSON file."""
    midi_path = Path(filepath)
    output_path = Path(json_output_path)
    output_path.parent.mkdir(parents=True, exist_ok=True)

    payload = {
        "midi_file": midi_path.name,
        "instruments": collect_instruments(midi_path),
    }

    output_path.write_text(
        json.dumps(payload, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )
    return output_path


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Inspect MIDI program_change messages and optionally write them to JSON."
    )
    parser.add_argument(
        "--input", "--file", "-i", "-f",
        dest="input",
        required=True,
        help="Path to the .mid/.midi file to analyze.",
    )
    parser.add_argument(
        "--json-output",
        help="Optional JSON path for writing the collected channel/program assignments.",
    )
    return parser.parse_args()

if __name__ == "__main__":
    args = parse_args()
    analyze_instruments(args.input)
    if args.json_output:
        output_path = write_instruments_json(args.input, args.json_output)
        print(f"\nSaved JSON to: {output_path}")
