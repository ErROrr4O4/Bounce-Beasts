# Environment Prerequisites & File Ingestion

## Dependency Check

Before running any workflow, verify the host has:

- `uv` installed and in PATH.
- `fluidsynth` installed and in PATH.
- The `assets/data/` and `assets/soundfront/` directories exist under the skill root.

## SoundFont Setup

System package managers often install a GM SoundFont under `/usr/share/sounds/sf2/`. Check there first:

```bash
ls /usr/share/sounds/sf2/FluidR3_GM.sf2
```

If found, create a symlink into the skill's `soundfront/` directory. **Watch out for spaces in filenames**—always quote the destination path or escape spaces:

```bash
ln -s /usr/share/sounds/sf2/FluidR3_GM.sf2 \
  "$HOME/.hermes/skills/music-skill/assets/soundfront/FluidR3_GM.sf2"
```

## Getting Files Into the Environment

The agent cannot receive drag-and-drop uploads from a user's local machine. Use one of these methods:

1. **Direct copy on the host** — place the `.mid` directly into the bundle directory (`assets/data/<song>/<song>.mid`).
2. **Download from a URL** — provide a direct HTTP(S) link to the file; the agent can fetch it with `curl`.
3. **SCP / rsync from another machine** — e.g.:
   ```bash
   scp song.mid ubuntu@host:~/.hermes/skills/music-skill/assets/data/song/song.mid
   ```

After ingestion, run **Workflow 1** (Analyze Instruments) and **Workflow 6** (MIDI → WAV) to initialise the bundle.
