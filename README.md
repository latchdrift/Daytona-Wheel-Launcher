# Daytona Wheel Launcher

A small launcher for the Sega Model 2 emulator that gets Daytona USA working with a modern PC wheel, pedals and H-shifter, without fighting the emulator's input menus.

[Leer en español](README.es.md)

## Why this exists

When I was about 15 I used to imagine playing Daytona USA at home, on my own screen, with my own wheel and proper force feedback. Many years later I finally have a Logitech G920 with an H-shifter, so this was the first thing I wanted to do with it. The Model 2 emulator runs it perfectly, but getting the wheel to work was a mess. The controls menu is awkward, the pedals came out inverted, once the controls file existed the keyboard shortcuts for Test and Service stopped working, the wheel buttons did nothing in the menus, and at one point everything froze in the middle of a race.

After a lot of trial and error (and reading the emulator's binary config byte by byte) I ended up with this: a launcher with a game list, a wheel test screen and a wizard that writes the controls file for you.

## What it does

- Lists your Model 2 racing games from the ROMS folder and launches them with Enter or double click
- Test screen that shows every axis and button of your wheel live, so you can see what Windows actually reads
- A wizard: turn the wheel, press each pedal, press the buttons you want for Start, Coin, the four view buttons and the four gears of an H-shifter, and it writes `CFG\daytona.input` for Daytona and all its variants
- Checkboxes for the stuff you usually want (fullscreen, widescreen, FSAA, force feedback, neutral when you release the shifter)
- A slider for force feedback strength that scales all of the emulator's FFB gains at once
- English or Spanish depending on your Windows language (or force it with `-Lang en` / `-Lang es`)

## Setup

1. Get the Model 2 Emulator 1.1a by ElSemi and put the `M2emulator_1.1a` folder next to these files. I don't include it here, and no ROMs either, you need your own.
2. Put your ROM zips in `M2emulator_1.1a\ROMS`. Daytona variants like GTX need the parent `daytona.zip` too.
3. Double click `Play.bat`.
4. Press "Test wheel and pedals", pick your wheel, press "Wizard" and follow the steps. Then "Save controls to Daytona".
5. Pick the game and press Enter.

Your folder should look like this:

```
Daytona-Wheel-Launcher\
  Play.bat
  Launcher.ps1
  M2emulator_1.1a\
    emulator_multicpu.exe
    EMULATOR.INI
    ROMS\daytona.zip ...
```

The first time you start Daytona, go into the Test menu (F2, or the button you chose) and set the network to "Single" if you get a NETWORK BOARD NOT PRESENT error. Also run the input test there to check everything moves the right way.

## Things I learned the hard way

- Never change your wheel software settings (G HUB, Logitech Profiler, etc.) or unplug the wheel while the emulator is open. The emulator keeps a dead handle and every input freezes until you restart it. This one cost me hours.
- Logitech pedals rest at the top of the axis, so both gas and brake need to be inverted. The wizard figures this out by itself.
- Once a game has its own `.input` file the default keyboard keys are gone, including F1/F2 for Service/Test. The launcher writes them back unless you assign wheel buttons.
- If you map controls by hand in the emulator menu, don't leave "Up 4" / "Down 4" style entries on the gears. Those are axis directions, not the d-pad, and they kept my first gear stuck on.
- Force feedback on the G920 felt right around 25 to 35%. At 100% the wheel goes crazy on the first crash.

The details of the `.input` format are in [docs/INPUT_FORMAT.md](docs/INPUT_FORMAT.md) and the settings I use are in [docs/MY_SETTINGS.md](docs/MY_SETTINGS.md), in case you want to write your own tool or support another game.

## Limits

- The wizard only writes the Daytona layout (Daytona USA, GTX, '93, Special Edition, Turbo, To The Maxx...). The other racing games show up in the list and launch fine, but their control layout is different, so for those use "Map controls in the emulator".
- Windows only. It's a PowerShell script with a WinForms window, no install needed.
- Tested with a Logitech G920 and its H-shifter. Other wheels should work since it just reads them like any Windows game controller, but tell me how it goes.

## Thanks

To ElSemi for the Model 2 emulator, still the best way to play these games more than ten years later. And to everyone in forums who documented bits of the input config over the years.

## The boring part

Fan project, no commercial purpose, not affiliated with Sega. No emulator, ROMs or game files are included. MIT license, see [LICENSE](LICENSE).
