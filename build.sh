#!/usr/bin/env bash
# Builds "Timetable Widget.app" (with its desktop widget) using only Apple's
# Command Line Tools — no Xcode project needed.
#
#   ./build.sh            build into ./build
#   ./build.sh install    build, copy to /Applications and launch
#   ./build.sh previews   render widget screenshots into ./docs
#   ./build.sh icon       regenerate Resources/AppIcon.icns
#   ./build.sh clean      remove ./build
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="Timetable Widget"
EXECUTABLE="TimetableWidgetApp"
BUNDLE_ID="${BUNDLE_ID:-app.timetablewidget.mac}"
VERSION="1.1.0"
BUILD_NUMBER="$(date +%Y%m%d%H%M)"
MIN_MACOS="14.0"
ARCHS="${ARCHS:-$(uname -m)}"   # e.g. ARCHS="arm64 x86_64" for a universal build

BUILD_DIR="build"
APP="$BUILD_DIR/$APP_NAME.app"
APPEX="$APP/Contents/PlugIns/TimetableWidget.appex"
INSTALL_DIR="${INSTALL_DIR:-/Applications}"

if ! xcrun --find swiftc >/dev/null 2>&1; then
  echo "Swift compiler not found. Install Apple's Command Line Tools first:" >&2
  echo "  xcode-select --install" >&2
  exit 1
fi
SDK="$(xcrun --sdk macosx --show-sdk-path)"

# compile <output> <module> <extra flags...> -- <sources...>
compile() {
  local out="$1" module="$2"; shift 2
  local flags=()
  while [[ "$1" != "--" ]]; do flags+=("$1"); shift; done
  shift
  local slices=()
  for arch in $ARCHS; do
    local slice="$BUILD_DIR/obj/$module-$arch"
    mkdir -p "$(dirname "$slice")"
    xcrun swiftc -sdk "$SDK" -target "$arch-apple-macos$MIN_MACOS" \
      -swift-version 5 -O -parse-as-library -module-name "$module" \
      ${flags[@]+"${flags[@]}"} "$@" -o "$slice"
    slices+=("$slice")
  done
  mkdir -p "$(dirname "$out")"
  if [[ ${#slices[@]} -gt 1 ]]; then
    lipo -create "${slices[@]}" -output "$out"
  else
    cp "${slices[0]}" "$out"
  fi
}

plist() {
  sed -e "s/__BUNDLE_ID__/$BUNDLE_ID/g" -e "s/__VERSION__/$VERSION/g" -e "s/__BUILD__/$BUILD_NUMBER/g" "$1" > "$2"
}

build() {
  echo "→ Building $APP_NAME ($ARCHS)"
  rm -rf "$APP"
  mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APPEX/Contents/MacOS"

  echo "  • widget extension"
  # Like Xcode, start the extension through _NSExtensionMain: it runs the
  # extension's service loop. With the plain Swift `main` the process would
  # register its widgets and exit at once, and they'd never show up.
  compile "$APPEX/Contents/MacOS/TimetableWidget" TimetableWidgetExtension \
    -application-extension -Xlinker -e -Xlinker _NSExtensionMain -- \
    Sources/Shared/*.swift Sources/WidgetUI/*.swift Sources/Widget/*.swift
  plist Resources/Widget-Info.plist "$APPEX/Contents/Info.plist"

  echo "  • app"
  compile "$APP/Contents/MacOS/$EXECUTABLE" Timetable -- \
    Sources/Shared/*.swift Sources/App/*.swift
  plist Resources/App-Info.plist "$APP/Contents/Info.plist"
  printf 'APPL????' > "$APP/Contents/PkgInfo"
  [[ -f Resources/AppIcon.icns ]] && cp Resources/AppIcon.icns "$APP/Contents/Resources/"

  echo "  • signing (ad-hoc, for this Mac)"
  codesign --force --sign - --timestamp=none --entitlements Resources/Widget.entitlements "$APPEX"
  codesign --force --sign - --timestamp=none --entitlements Resources/App.entitlements "$APP"
  codesign --verify --deep --strict "$APP"

  echo "✓ Built $APP"
}

install_app() {
  build
  local dest="$INSTALL_DIR/$APP_NAME.app"
  echo "→ Installing to $dest"

  # Only ever replace a copy of this app — never another app with the same name.
  if [[ -e "$dest" ]]; then
    local existing_id
    existing_id="$(defaults read "$dest/Contents/Info" CFBundleIdentifier 2>/dev/null || true)"
    if [[ "$existing_id" != "$BUNDLE_ID" ]]; then
      echo "✗ $dest already exists and is a different app (${existing_id:-unknown}). Leaving it alone." >&2
      echo "  Install somewhere else instead, e.g.: INSTALL_DIR=~/Applications ./build.sh install" >&2
      exit 1
    fi
    osascript -e "if application id \"$BUNDLE_ID\" is running then tell application id \"$BUNDLE_ID\" to quit" >/dev/null 2>&1 || true
    sleep 0.5
    rm -rf "$dest"
  fi
  mkdir -p "$INSTALL_DIR"
  ditto "$APP" "$dest"
  # Register the installed copy with the system, and forget the one in ./build
  # so the two don't compete for the widget.
  local lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
  "$lsregister" -u "$PWD/$APP" >/dev/null 2>&1 || true
  "$lsregister" -f "$dest" >/dev/null 2>&1 || true
  pluginkit -a "$dest/Contents/PlugIns/TimetableWidget.appex" >/dev/null 2>&1 || true
  # A widget process left over from the previous version keeps drawing with the
  # old build number, and macOS throws those drawings away (black widgets).
  # Stop it; macOS starts the new one when it next needs the widget.
  pkill -f "$APP_NAME.app/Contents/PlugIns/TimetableWidget.appex/" 2>/dev/null || true
  open "$dest"
  echo "✓ Installed. Right-click your desktop → Edit Widgets → search “Timetable Widget”."
}

previews() {
  echo "→ Rendering widget previews"
  local tool="$BUILD_DIR/render-previews"
  compile "$tool" RenderPreviews -- \
    Sources/Shared/*.swift Sources/WidgetUI/*.swift Sources/App/WeekGrid.swift Sources/Previews/*.swift
  "$tool" docs
}

icon() {
  echo "→ Drawing app icon"
  local set="$BUILD_DIR/AppIcon.iconset"
  rm -rf "$set" && mkdir -p "$set"
  xcrun swift Scripts/make_icon.swift "$set"
  iconutil -c icns "$set" -o Resources/AppIcon.icns
  echo "✓ Resources/AppIcon.icns"
}

case "${1:-build}" in
  build) build ;;
  install) install_app ;;
  previews) previews ;;
  icon) icon ;;
  clean) rm -rf "$BUILD_DIR" ;;
  *) echo "usage: $0 [build|install|previews|icon|clean]" >&2; exit 1 ;;
esac
