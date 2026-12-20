# NOVA LAUNCHER BY NOXX v4

Run only `Nova_Launcher_by_Noxx.exe` (a single file; no `.bat` files or manual extraction required).

Nova is a native Windows application that uses PowerShell 5.1 and Windows Forms, both included with Windows 10/11.

## 1. Paths
Select your `PascalVODKA` folder (containing `vodka.exe`) and your `game_scarlett_master.exe`.

## 2. Performance & VRAM
Go to **Performance & VRAM > Optimize for My GPU** (automatically applies recommended settings based on your hardware).

## 3. Fixes & Logs
Go to **Fixes & Logs > Precompile Shaders** (takes 10–30 minutes and only needs to be done once).

This has the biggest impact on stuttering and texture pop-in.

## 4. Home > Play
Launch the game.

In-game controls:
- **F9** = FPS overlay
- **F10** = Settings (upscaler and frame generation)

## Notes
- Nova does not perform any measurements. It only uses options documented by PascalVODKA (`LARP_*`) and frame generation based on the developers' recommendations.
- **GTX 1060 3 GB** does not meet the minimum requirement of 6 GB VRAM.
- Settings file: `%APPDATA%\NovaLauncherByNoxx\nova-settings.json`
- If an error occurs, a window containing the log will appear. Log location: `%TEMP%\NovaLauncherByNoxx\runtime.log`
- The `.exe` is not digitally signed. Windows SmartScreen may display an "Unknown Publisher" warning. Antivirus software may also interfere due to the use of hidden PowerShell.

Nova does not include the runtime or the game.

**PascalVODKA (GPL-3.0-or-later):** https://github.com/CheatoOfficial/pascalvodka