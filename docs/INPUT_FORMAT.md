# The `CFG\<game>.input` format (Model 2 Emulator 1.1a)

Figured out by mapping controls in the emulator menu and diffing the file, then confirming in the game's own input test. Only the Daytona layout is fully mapped here. Other games use the same encoding but a different list of controls.

The file is a flat list of 4-byte entries, one per control, followed by 8 flag bytes. For Daytona it is 104 bytes: 24 entries (96 bytes) + 8 bytes.

## Entry encoding

Analog axis:

| byte | value |
|---|---|
| 0 | axis index, in the order the emulator numbers them: 0 = X, 1 = Y, 2 = Rz, 3 = Z/Slider, 4 = Rx, 5 = Ry (only axes the device reports count) |
| 1 | joystick number (1 = first device) + 0x10 if inverted |
| 2 | 0 |
| 3 | 0xFF (marks it as an axis) |

Joystick button `n` (1-based):

```
v = n * 16
byte0 = v & 0xFF
byte1 = joy + 16 * (v >> 8)
byte2 = byte3 = 0
```

So button 13 on joy 1 is `D0 01 00 00` and button 16 is `00 11 00 00`.

Keyboard key: byte0 = DirectInput scan code, byte1 = 0. For example F1 = `3B 00`, F2 = `3C 00`.

Gotcha: codes that look like "Up 4" / "Down 4" in the menu are axis directions. If one ends up on a gear entry, that gear reads as permanently pressed.

## Daytona layout

| offset | control |
|---|---|
| 0, 4, 8, 12 | (unused here, left at 0) |
| 16 | Steering (axis) |
| 20 | Accelerator (axis) |
| 24 | Brake (axis) |
| 28, 32, 36, 40 | Shift 1, 2, 3, 4 |
| 44 | (unused) |
| 48, 52, 56, 60 | VR1, VR2, VR3, VR4 (view buttons) |
| 64 | Start |
| 68 | Coin 1 |
| 72 | (unused) |
| 76 | Service |
| 80 | Test |
| 84 to 95 | (unused) |
| 96, 97, 98 | analog flags for steering, accelerator, brake (1 = analog) |
| 99 to 103 | 0 |

## Example

My G920 + H-shifter (joy 1): steering X, gas Y inverted, brake Rz inverted, gears on buttons 13 to 16, Start on 1, Coin on 2, views on 5 and 6, Service/Test on F1/F2:

```
16: 00 01 00 FF    20: 01 11 00 FF    24: 02 11 00 FF
28: D0 01 00 00    32: E0 01 00 00    36: F0 01 00 00    40: 00 11 00 00
48: 60 01 00 00    52: 50 01 00 00    56: 60 01 00 00    60: 50 01 00 00
64: 10 01 00 00    68: 20 01 00 00
76: 3B 00 00 00    80: 3C 00 00 00
96: 01 01 01 00
```
