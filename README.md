# SHASTRABHRIT

The Ramayana of Valmiki as a third-person action game: six kandas, 120 scenes, 72 fights, each beat cited to its sarga.

## Play the desktop version
- **Windows**: unzip and open `SHASTRABHRIT.exe`. If SmartScreen warns about an unknown publisher, choose More info, then Run anyway.
- **macOS**: unzip and open `SHASTRABHRIT.app`. It is not notarized by Apple, so the first time allow it under System Settings, Privacy & Security, Open Anyway.
- **Linux**: unzip and run `SHASTRABHRIT.x86_64`.

It needs a graphics card with Vulkan, Direct3D 12 or Metal. If it runs slowly, lower **Settings, Graphics**. F11 switches full screen.

To build it: install the Godot 4.6 export templates, then
```
mkdir -p build/windows build/macos build/linux
godot --headless --path . --export-release Windows
godot --headless --path . --export-release macOS
godot --headless --path . --export-release Linux
```

## Play from the project
1. Install Godot 4.6 (standard build).
2. Import this folder in the Project Manager. The first import of the models takes a few minutes.
3. Press F5. Every scene can also be opened from **Kandas** on the title screen.

| Action | Keyboard and mouse | Gamepad |
|---|---|---|
| Move, look | WASD, mouse | Sticks |
| Attack or loose an arrow | Left mouse | Right trigger |
| Aim | Right mouse | Left trigger |
| Dodge | Space | B |
| Sprint | Shift | Left stick |
| Interact, next line | E | A |
| Next weapon | Q | Right shoulder |
| Pause | Esc | Start |

## Check
```
python3 tools/validate_story.py
godot --headless --path . -s tests/test_story.gd -- --kanda=yuddha --part=1/3
godot --headless --path . -s tests/test_combat.gd
godot --headless --path . -s tests/test_world.gd
```

`docs/CONTRACT.md` holds the rules and the data format, `docs/CASTING.md` who wears what, `docs/sources/` which sargas each kanda was written from.
Use the Forward+ renderer. Compatibility draws the models' vertex colours too dark.
