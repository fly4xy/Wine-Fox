# Wine Fox's patch pack for prefixes

Fixes to Windows modules of Wine (PE) that Wine Fox puts into one prefix (Tools, Patches),
leaving the Wine build as it is. They are part of the launcher: the AppImage carries them built
(`opt/patches/wine-fox-fixes`), with these patches as their source.

They are not Wine-Fx patches and never go into a Wine-Fx build: Wine-Fx
([fly4xy/Wine-fx](https://github.com/fly4xy/Wine-fx)) has only the fixes that cannot go into a
prefix (Unix modules: win32u, the display drivers, ntdll). `build-pack.sh` applies these patches
to a Wine-Fx build tree only for as long as it builds the modules, then takes them off and builds
Wine's own modules again.

| Patch | Module | What it fixes |
|---|---|---|
| 0001 comdlg32 | comdlg32 + `helper/wine-native-filedialog` | Open, Save and Select Folder show the desktop's own file dialogs (KDE, GNOME) |
| 0002 user32 | user32 | files dragged from the Linux file manager reach programs that take them slowly (Unreal Engine); tooltips do not show over other applications (with Wine-Fx's 0001, which answers whether the pointer is over a Wine window) |
| 0004 cmd | cmd.exe | `.bat` scripts that lock files (Unreal Engine's Build.bat) run instead of ending at once |
| 0005 ole32 | ole32 | the Epic Games Launcher does not crash at start |

The numbers are the ones these patches had in Wine-Fx before it became a repository of its own.

## Building the pack

Wine-Fx's `build.sh <version> --all` first (its build tree is used, `../wine-fx` next to
`wine-fox` by default), then from the `wine-fox` folder:

```bash
bash prefix-patches/build-pack.sh 11.22
bash packaging/build-appimage.sh      # takes prefix-patches/work/<newest>/prefix-pack
```

The pack is made in `prefix-patches/work/` (not in the repository). `prefix-pack.toml` lists the
parts and their files; `build-pack.sh` adds `made_for`. The modules fit the Wine version they
were built for: Wine Fox warns when a prefix runs another one.
