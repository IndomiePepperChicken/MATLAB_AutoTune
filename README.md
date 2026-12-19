# Auto-Tune (MATLAB)

Needs MATLAB R2021a or newer with the Signal Processing Toolbox (`medfilt1`, and `resample` when a recording isn't 44.1 kHz). The Audio Toolbox is only needed for `shiftAudio.m` (the earlier pitch shifter), which `runTests` section 5 uses.

## Run

1. Open this folder in MATLAB.
2. Put your recordings (.wav, .mp3, .m4a, .flac) in `clips/`. They show up in the Clip menu. You can also use "Load audio file...".
3. Run `AutoTuneApp`.
4. Run `runTests` one section at a time to check each block, and `runExperiments` for the results plots.

## How it works

The audio is split into frames (1024 samples, a new one every 512 samples at 44.1 kHz). Each frame goes through these blocks in order:

**Sensor** (`detectPitch`) → **smoothing** (`lowpass1`) → **reference** (`pickTarget`) → **error and retune filter** (`lowpass1`) → **actuator** (`psolaShift`)

This is closer to a **feedforward** (open-loop) design than a feedback loop. The correction is worked out from the input pitch, and the shift is applied without checking the result. The output pitch is measured afterwards, but only to report the remaining error. It is never fed back to adjust the shift.

## Files

| File | Role |
|---|---|
| `AutoTuneApp.m` | The app: controls, plot, playback, and saving |
| `autotune.m` | Full processing chain (sensor → controller → actuator) |
| `detectPitch.m` | Sensor |
| `lowpass1.m` | First-order filter, used twice: sensor smoothing and retune filter |
| `pickTarget.m` | Reference: nearest allowed note, with hysteresis |
| `allowedNotes.m` | Notes in the chosen key and scale |
| `psolaShift.m` | Actuator: TD-PSOLA pitch shifting (current) |
| `shiftAudio.m` | Earlier actuator: block-wise `shiftPitch` with crossfades. Replaced by `psolaShift` because it sounded grainy; kept to show how the design developed |
| `hz2note.m` | Hz to note number |
| `plotPitch.m` | The pitch plot |
| `makeTestSignal.m` | Synthetic test signals with known pitch |
| `runTests.m` | Correctness tests, one section per block; section 5 compares the two shifters |
| `runExperiments.m` | Parameter sweeps for the results |