# PS3 XMB V2 (port): a KDE Plasma 6 wallpaper

A live PS3 XMB-style wallpaper for KDE Plasma 6: the animated wave, the PS3 monthly background colours and
the drifting sparkles. Personal use only, see [Credits and licence](#credits-and-licence).

It started as a port of the **"PS3 XMB V2"** Wallpaper Engine scene
([Steam Workshop 2538713679](https://steamcommunity.com/sharedfiles/filedetails/?id=2538713679)), because
the Wallpaper Engine plugin for KDE crashes Plasma when it loads that scene. The wave and particles were then
toned down toward the real PS3's proportions (a flatter, thinner wave and smaller glitter).

## Install

Needs KDE Plasma 6, Qt's shader compiler (`/usr/lib/qt6/bin/qsb`, from `qt6-shadertools`) and `kpackagetool6`.

```bash
./install.sh              # compile the shader, install or upgrade, restart plasmashell
./install.sh --no-restart # same, without restarting Plasma
```

Then right-click the desktop → **Desktop and Wallpaper** → Wallpaper type **PS3 XMB V2 (port)**.

Plasma keeps already-loaded QML in memory, so after changing anything you need to restart its shell
(`install.sh` does this) before the change shows up.

## Settings

There's no settings page yet. Change these near the top of `package/contents/ui/Xmb.qml` and re-run `./install.sh`:

| Property | Default | Meaning |
|---|---|---|
| `month` | `4` | PS3 background colour, 1-12 (4 = April, pink; 8 = August, blue) |
| `night` | `0.0` | 0 = day colours, 1 = night colours |
| `waveColor` | `"white"` | Colour of the wave |
| `waveMid` | `0.55` | Resting height of the wave (0 = top, 1 = bottom) |
| `waveAmp` | `0.45` | Up/down swing (1 = the Wallpaper Engine original) |
| `waveThick` | `0.7` | Thickness (1 = the Wallpaper Engine original) |
| `particleScale` | `0.4` | Size of the sparkles and soft dots (1 = the Wallpaper Engine original) |

The animation pauses on a screen while a maximised or full-screen window covers it.

## How it works

| File | What it is |
|---|---|
| `shaders/xmb.frag` | Background (monthly colour strips) + wave + particle compositing. Compiled to `package/contents/ui/xmb.frag.qsb` |
| `package/contents/ui/Xmb.qml` | The wallpaper: the shader plus two Qt Quick particle systems that follow the wave |
| `package/contents/ui/main.qml` | Plasma wrapper: hosts `Xmb.qml` and pauses it under maximised windows |
| `package/contents/ui/Day.png`, `Night.png` | The PS3 monthly colour strips (12 months, 64x32 each) |
| `package/contents/ui/halo_6.png` | Wallpaper Engine's particle sprite (a soft-edged white disc) |
| `package/contents/ui/colortable.png`, `opacity_*.png` | The original particle operators (colour change, fade, twinkle) baked into lifetime tables |
| `tools/extract-assets.py` | Re-extracts `Day.png`, `Night.png` and `halo_6.png` from your own Wallpaper Engine install |
| `tools/make-tables.py` | Rebuilds the lifetime tables |
| `install.sh` | Compile, install or upgrade, restart Plasma |

What's carried over from the original scene:

- **Background**: `bkg_ps3_gradient.frag`, sampling a month's strip from the day/night textures.
- **Wave**: `wavegfxv3.frag` (the scene's "Smooth" wave), drawn as brightness and added on top of the background.
- **Sparkles** (`new_particle_system_copy1`): 8 emitters spaced along the wave, which follow its curve, with
  the original rates, lifetimes, drift and colour change. They go through the scene's post-processing threshold
  (0.46 / transition 6 / power 4.65 / boost 1.13) and a light blur, so only the brighter ones show at a time.
- **Out-of-focus dots** (`outoffocus`): a few large, faint discs, mostly at the edges.

Left out: the clock overlay and the optional bloom (bloom is off by default in the original).

### Testing outside Plasma

`Xmb.qml` doesn't depend on Plasma, so it can be previewed with the `qml` tool in a plain `Window`.
`QT_FORCE_STDERR_LOGGING=1` makes QML errors print to the terminal instead of the journal.

## Credits and licence

- The wave shader, colour strips and particle settings come from **"PS3 XMB V2"** by its Steam Workshop author.
- `halo_6.png` is Wallpaper Engine's built-in particle texture.
- The look is of course Sony's PlayStation 3 XMB.

Because of that, this repository is for **personal use**. Don't redistribute it or make it public without the
Workshop author's permission. The KDE/Qt glue (`main.qml`, the particle setup in `Xmb.qml`, the scripts) is
original to this port.
