<p align="center">
  <img src="docs/icon.png" width="128" alt="Timetable Widget icon">
</p>

<h1 align="center">Timetable Widget</h1>

<p align="center">
  <b>Your class schedule, right on your Mac's desktop.</b><br>
  A free, minimalist timetable app for macOS with native desktop widgets<br>that show what class you have <b>now</b> and what's <b>next</b>.
</p>

<p align="center">
  <a href="https://github.com/maximotomilloso78-crypto/timetable-widget/releases/latest/download/Timetable-Widget.zip"><img src="https://img.shields.io/badge/Download_for_macOS-111111?style=for-the-badge&logo=apple&logoColor=white" alt="Download for macOS"></a>
</p>

<p align="center">
  <a href="https://github.com/maximotomilloso78-crypto/timetable-widget/releases/latest"><img src="https://img.shields.io/github/v/release/maximotomilloso78-crypto/timetable-widget?label=version&color=111111" alt="Latest version"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-111111" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/Apple_silicon_%26_Intel-111111" alt="Apple silicon and Intel">
  <img src="https://img.shields.io/badge/price-free-2ea44f" alt="Free">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/maximotomilloso78-crypto/timetable-widget?color=111111" alt="MIT license"></a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/widgets-dark.png">
    <img src="docs/widgets-light.png" alt="The Up Next, Today and Week widgets on the desktop">
  </picture>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/app-dark.png">
    <img src="docs/app-light.png" alt="The week editor">
  </picture>
</p>

## Features

- **Week editor.** Your classes as color-coded blocks on a clean weekly grid.
  Double-click the grid to add a class there, click a block to edit it, and
  right-click it to duplicate or delete.
- **Subjects.** Give each subject a name, teacher and color once, then reuse it
  across the week. Add a class to several days in one go.
- **Desktop widgets**
  - **Up Next** (small, medium): the current class with a progress bar and the
    time left, or a countdown to the next one, plus what comes after.
  - **Today** (large): the whole day, with past classes faded and the current
    one highlighted.
  - **Week** (large, extra large): a small grid of your week with a "now" line.
- Light and dark mode, and it follows your locale's 12/24-hour time.
- Export and import your timetable as JSON.

## Install

### Download

1. Download **[Timetable-Widget.zip](https://github.com/maximotomilloso78-crypto/timetable-widget/releases/latest/download/Timetable-Widget.zip)**.
   It runs on macOS 14 Sonoma or later, on Apple silicon and Intel Macs.
2. Unzip it and drag **Timetable Widget** into your **Applications** folder.
3. Open it. The first time, macOS says it can't check the app for malicious software,
   because it isn't signed with a paid Apple developer account. Go to
   **System Settings → Privacy & Security**, scroll down and click **Open Anyway**
   next to Timetable Widget. You only do this once.

If macOS still won't open it (or says it's damaged), run this in Terminal and open it again.
It removes the "downloaded from the internet" mark macOS put on the app:

```bash
xattr -dr com.apple.quarantine "/Applications/Timetable Widget.app"
```

### Build it yourself

You need **macOS 14 Sonoma or later** and Apple's free **Command Line Tools**
(you don't need the full Xcode app):

```bash
xcode-select --install
```

Then build and install:

```bash
git clone https://github.com/maximotomilloso78-crypto/timetable-widget.git
cd timetable-widget
./build.sh install
```

This builds `Timetable Widget.app`, copies it to `/Applications` and opens it.
It never replaces a different app that happens to have the same name.

### Add the widget

Open the app once, then right-click the desktop → **Edit Widgets…** → search for
**Timetable Widget** → drag **Up Next**, **Today** or **Week** onto your desktop.

## Build commands

| Command | What it does |
| --- | --- |
| `./build.sh` | Build `build/Timetable Widget.app` |
| `./build.sh install` | Build, install to `/Applications` and launch |
| `./build.sh previews` | Render widget and app screenshots into `docs/` |
| `./build.sh icon` | Redraw `Resources/AppIcon.icns` |
| `ARCHS="arm64 x86_64" ./build.sh` | Universal build |
| `BUNDLE_ID=com.you.timetable ./build.sh` | Use your own bundle identifier |

## How it works

The project has no Xcode project file. `build.sh` compiles the app and the widget
extension with `swiftc`, puts them together into an app bundle and signs it.
Like Xcode, it links the extension with `-e _NSExtensionMain`. With Swift's plain
`main` the widget process would start, register its widgets and exit at once,
and macOS would never list it.

```
Sources/
  Shared/     model, schedule logic, storage, palette (app + widget)
  App/        SwiftUI app: week grid, editors, settings
  WidgetUI/   widget views (also used to render previews)
  Widget/     WidgetKit bundle and timeline provider
  Previews/   renders README screenshots with ImageRenderer
Resources/    Info.plists, entitlements, app icon
Scripts/      icon generator
```

The app saves your timetable to
`~/Library/Application Support/Timetable Widget/timetable.json`, then asks WidgetKit to
reload. Widgets have to run sandboxed, so the widget gets a read-only exception
for that one folder (`Resources/Widget.entitlements`). This avoids App Groups,
which would need a paid Apple developer account.

Each widget timeline has an entry at every class start and end and at midnight. While
something changes by the minute (a class in progress, a countdown to a class later that
day, or the Week widget's "now" line during school hours) it also has one a minute, for
the next hour. At night and on days off the widgets aren't redrawn at all.

## Customize

- **Colors:** `Sources/Shared/Palette.swift`
- **Sample week:** `Sources/Shared/Sample.swift`
- **Widget layouts:** `Sources/WidgetUI/WidgetViews.swift`

## License

MIT
