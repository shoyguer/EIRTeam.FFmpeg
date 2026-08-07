# EIRTeam.FFmpeg test project

Open this folder in **Godot 4.7+** (Forward+). Main scene is already set.

## What is here

- `addons/ffmpeg` — freshly built GDExtension (debug + release DLLs + FFmpeg DLLs)
- `videos/` — synthetic clips (external sample downloads were blocked on this machine)
- `scenes/main.tscn` — click clips and run P0 checks

## How to run

1. Open Godot
2. Import / open `test_project`
3. Press Play (F5)
4. Use Forward+ renderer (project is already set to that)

After rebuilding the extension:

```powershell
cd gdextension_build
scons platform=windows target=template_debug ffmpeg_path="../ffmpeg-master-latest-win64-lgpl-godot" debug_symbols=no
Copy-Item -Recurse -Force build\addons\ffmpeg\* ..\test_project\addons\ffmpeg\
```

## Clip checklist

| Clip | What to verify |
|---|---|
| HD BT709 + audio | Plays, sound OK, HD colors look sane |
| SD BT601 + audio | Plays, SD path works |
| HD / SD color bars | Bars look correct vs VLC/mpv |
| HD full range | Not crushed vs limited clips |
| Seek short | Seek mid + Seek spam: audio recovers, no stuck buffer |
| Silent | No crash / no error spam |
| Loop 15s | Enable Loop, let it finish, should restart |

## Notes

- Prefer comparing picture to VLC or mpv for color bars.
- External Big Buck Bunny URLs failed to download here. You can drop any `.mp4` into `videos/` and add it to `scripts/test_harness.gd` `CLIPS`.
