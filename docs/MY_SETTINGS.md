# The settings I use (Logitech G920, G HUB)

From `M2emulator_1.1a\EMULATOR.INI`. The launcher's checkboxes and slider write these for you.

```
[Renderer]
FullScreenWidth=1920
FullScreenHeight=1080
WideScreenWindow=1
FSAA=1
AutoFull=1

[Input]
XInput=0
EnableFF=1
HoldGears=1

FE_CENTERING_Gain=0.16
FE_CLUTCH_Gain=0.32
FE_LEFT_Gain=0.32
FE_RIGHT_Gain=0.32
FE_UNCENTERING_Gain=0.32
```

Notes:

- `XInput=0`. The G920 is a DirectInput device; with XInput on, the emulator may grab the wrong device first.
- `HoldGears=1` makes the car drop to neutral when the shifter is in the middle, which is how an H-shifter should behave. If you use paddles instead, turn on `UpDownGears` (the "Sequential shifting" checkbox).
- The FFB slider scales all gains together from these base values: centering 0.5, everything else 1.0. 32% gives the numbers above. Between 25 and 35% felt good to me on the G920.
