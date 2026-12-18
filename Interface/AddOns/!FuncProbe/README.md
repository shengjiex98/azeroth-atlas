# Func Probe

Func Probe times the functions, frame scripts, timers and hooks of chosen addons and saves the frames where they ran slow to `FuncProbeDB`. Use it to find which addon causes a stutter.

Timing slows the addons it watches, so the probe is off by default and runs for a limited window:

1. Turn on Func Probe in the addon list. The next load opens a 2-hour window, and chat shows when it ends.
2. Reload as often as you like inside the window. The probe keeps running.
3. The first load after the window ends times nothing and turns Func Probe off for every character.

`tools/probe_run.py` drives test runs from the machine that serves this folder. It writes `Control.lua` (targets, run length, a window length in `hours`), and each new run opens a fresh window. Set `FOREVER_DATA_DIR` to the folder that holds the synced `WTF/`.

In game, `/funcprobe` prints the slowest functions, `/funcprobe targets A B` picks the addons to watch from the next load, and `/funcprobe stop` ends watch mode.
