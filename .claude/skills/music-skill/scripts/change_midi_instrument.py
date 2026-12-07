# /// script
# requires-python = ">=3.10"
# dependencies = ["mido>=1.3.3"]
# ///
import argparse
from pathlib import Path

import mido


def replace_program(
    input_path: Path,
    output_path: Path,
    channel: int,
    from_program: int | None,
    to_program: int,
) -> int:
    """
    Replace program_change messages on a specific MIDI channel.

    Args:
        input_path: Source MIDI file.
        output_path: Destination MIDI file.
        channel: MIDI channel (0-15).
        from_program: Only replace this program number if provided.
                      If None, replace all program_change on the channel.
        to_program: Target program number (0-127).

    Returns:
        Count of replaced program_change messages.
    """
    mid = mido.MidiFile(str(input_path))
    replaced = 0

    for track in mid.tracks:
        for msg in track:
            if msg.type != "program_change" or msg.channel != channel:
                continue

            if from_program is not None and msg.program != from_program:
                continue

            msg.program = to_program
            replaced += 1

    if from_program is not None and replaced == 0:
        # Collect all programs actually present on the channel for a helpful error message
        actual_programs = sorted({
            msg.program
            for track in mid.tracks
            for msg in track
            if msg.type == "program_change" and msg.channel == channel
        })
        raise ValueError(
            f"No program_change with program={from_program} found on channel {channel}. "
            f"Programs actually present on channel {channel}: {actual_programs or 'none'}"
        )

    mid.save(str(output_path))
    return replaced


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Replace MIDI instrument (program_change) on a channel."
    )
    parser.add_argument(
        "--input",
        "-i",
        help="Input MIDI file path.",
    )
    parser.add_argument(
        "--output",
        "-o",
        help="Output MIDI file path.",
    )
    parser.add_argument(
        "--channel",
        "-c",
        type=int,
        help="Target MIDI channel (0-15).",
    )
    parser.add_argument(
        "--from-program",
        type=int,
        help="Only replace this source program (0-127). Use -1 to replace all on channel.",
    )
    parser.add_argument(
        "--to-program",
        type=int,
        help="Target program (0-127). 0=Acoustic Grand Piano, 1=Bright Acoustic Piano.",
    )
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    input_path = Path(args.input)
    output_path = Path(args.output)

    if not input_path.exists():
        raise FileNotFoundError(f"Input file not found: {input_path}")

    if not (0 <= args.channel <= 15):
        raise ValueError("channel must be in 0-15")
    if not (0 <= args.to_program <= 127):
        raise ValueError("to-program must be in 0-127")

    from_program = None if args.from_program == -1 else args.from_program
    if from_program is not None and not (0 <= from_program <= 127):
        raise ValueError("from-program must be in 0-127, or -1 for all")

    replaced = replace_program(
        input_path=input_path,
        output_path=output_path,
        channel=args.channel,
        from_program=from_program,
        to_program=args.to_program,
    )

    print(f"Done. Replaced {replaced} message(s).")
    print(f"Saved to: {output_path}")


if __name__ == "__main__":
    main()
