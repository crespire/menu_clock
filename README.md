# Menu Clock

A macOS menu bar app that shows the date and time in a time zone you choose, in the same format as the system clock: `Wed Dec 9 14:30 UTC`.

Click the clock to choose a time zone. The menu has the system time zone, UTC, and one submenu for each region (America, Europe, Asia and others). The app saves the choice and uses it again at the next launch. The time shows in 12-hour or 24-hour format, as set in System Settings.

## Requirements

- macOS 13 (Ventura) or later.
- Swift 6, from Xcode or the Xcode Command Line Tools (`xcode-select --install`).

## Run during development

```sh
swift run
```

This runs the program without the app bundle. The clock appears in the menu bar until you stop the command with Ctrl-C. This copy saves its time zone choice apart from the installed app.

## Build the app

```sh
./scripts/bundle.sh
```

The script does four things:

1. `swift build -c release` compiles the program into one executable file.
2. The script puts the executable in an app bundle, `build/Menu Clock.app`, and writes the bundle's `Info.plist`. The plist sets the bundle identifier `com.crespire.menuclock`, the minimum macOS version, and `LSUIElement`, which makes the app a menu bar app with no Dock icon.
3. `sips` scales `assets/AppIcon.png`, the 1024-pixel icon master, to each size an icon needs, and `iconutil` puts them in `AppIcon.icns`. To change the icon, replace the PNG and build again.
4. `codesign --sign -` gives the bundle an ad-hoc signature, so that macOS opens the app on the Mac that built it.

The bundle has this layout:

```
build/Menu Clock.app/
└── Contents/
    ├── Info.plist
    ├── MacOS/MenuClock
    └── Resources/AppIcon.icns
```

## Install

1. Run `./scripts/bundle.sh`.
2. Copy `build/Menu Clock.app` into `/Applications`.
3. Open `/Applications/Menu Clock.app`.
4. To open the app at login, choose Open at Login from the clock's menu. The app then shows in System Settings → General → Login Items. macOS records the app's path, so do this after the copy into `/Applications`, not from `build/`.

## Update

1. Quit Menu Clock from its menu (⌘Q).
2. Run `./scripts/bundle.sh`.
3. Copy `build/Menu Clock.app` into `/Applications` and replace the old copy.
4. Open `/Applications/Menu Clock.app`.

## Position in the menu bar

Hold ⌘ and drag the clock to a new position. macOS keeps the position after a quit or a restart. The system clock always stays at the right end of the menu bar, with Control Center to its left, so the closest position for Menu Clock is to the left of Control Center. To remove system icons between the two clocks, drag them off the menu bar with ⌘ held, or set them to "Don't Show in Menu Bar" in System Settings → Control Center.

## Settings

The app keeps the time zone choice in `~/Library/Preferences/com.crespire.menuclock.plist`.

## Remove

macOS does not remove an app's login item or settings when the app goes to the Trash. To remove the app and both of them:

1. Choose Open at Login from the clock's menu, so that it has no checkmark. This removes the login item.
2. Quit Menu Clock from its menu (⌘Q).
3. Remove the app and its settings:

```sh
rm -rf "/Applications/Menu Clock.app"
defaults delete com.crespire.menuclock
rm -f ~/Library/Preferences/com.crespire.menuclock.plist
```

`defaults delete` removes the settings, but the empty file can stay until the next login; the last command removes it.

## Limits

- **Other Macs block the app.** The ad-hoc signature does not identify a developer, so macOS refuses to open a downloaded copy. To share the app, sign it with an Apple Developer ID and notarize it with Apple.
- **Apple silicon only.** The script builds for arm64. To build one app for Apple silicon and Intel Macs, add `--arch arm64 --arch x86_64` to both `swift build` commands in `scripts/bundle.sh`.
## Notes on UTC

The UTC menu item uses the time zone identifier `Etc/UTC`. Foundation changes the identifier `UTC` to `GMT`, and the clock would then show "GMT". Both are a fixed offset of zero with no summer time, so the time is the same; only the label differs. `Europe/London` is different: it shows "GMT" in winter and "BST", one hour ahead, in summer.
