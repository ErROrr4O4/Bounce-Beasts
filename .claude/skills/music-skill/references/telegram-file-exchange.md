# Telegram MIDI File Exchange

**Context:** The user is communicating via Telegram.

## Receiving MIDI Files

Telegram does not accept bare `.mid` files as documents (supported types do not include `.mid`).
If a user wants to send a `.mid` file, they must wrap it in a `.zip` archive first.

**Extraction workflow:**
```bash
cd /tmp && unzip -o "/path/to/song.mid.zip" -d song_extracted
```

## Sending MIDI Files Back

When returning a modified `.mid` file to the user, re-pack it into `.zip` so Telegram will accept it.

Preferred:
```bash
zip /tmp/song-return.zip "path/to/modified.mid"
```

Fallback (if `zip` CLI is not installed):
```python
import zipfile
import os

mid_path = "/path/to/modified.mid"
zip_path = "/tmp/song-return.zip"

with zipfile.ZipFile(zip_path, 'w', zipfile.ZIP_DEFLATED) as zf:
    zf.write(mid_path, os.path.basename(mid_path))
```

Then include in the response text:
```
MEDIA:/tmp/song-return.zip
```

## Sending WAV Renders

FluidSynth WAV renders of full songs can be very large (e.g., ~170 MB for a ~6-minute composition).
Telegram may reject such large files. Recommended options:

1. **Send `.mid` only** (typically under 50 KB even after zipping) and let the user render locally.
2. **Compress to MP3/OGG** with `ffmpeg` before sending (requires `ffmpeg` installed).
3. **Render a short preview segment** via FluidSynth, then compress. Example:
   ```bash
   # Render 30 seconds starting at 60s
   fluidsynth -ni -F preview.wav -r 44100 "$SF2" "$MIDI"
   ffmpeg -i preview.wav -ss 60 -t 30 -q:a 2 preview.mp3
   ```
4. **Warn the user** about the WAV size and ask if they want it before rendering.
