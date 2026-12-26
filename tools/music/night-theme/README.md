# Night theme: "The Lantern Glints Back"

The source of `assets/audio/night_calm.ogg` and `assets/audio/night_attack.ogg`:
two layers of one loop, 24 bars at 88 BPM in A minor, 65.45 seconds each.
They must keep the same length, because the game plays them locked together.

- `song.json` is the editable project for
  [music-skill](https://github.com/owoevan-dev/music-skill) 0.19.0 (MIT).
- `night-theme.mid` is the same score as MIDI.

Written by Claude note by note, without an audio-generation model. The recorded
instruments are CC0 (VSCO 2 CE, VCSL, Karoryfer x bigcat cello) or free for any
use (University of Iowa alto flute). To re-render, install music-skill with its
banks `vcsl,vcsl_world,vsco_strings,cello_bigcat,iowa_winds` and run
`studio.py render` on `song.json`; the layers come out in `layers/`.
