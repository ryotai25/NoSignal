# NoSignal

Logically disconnects external displays on macOS. Hotkeys included.

NoSignal is a menu bar app that turns an external display off for macOS without unplugging the cable: the display leaves the desktop layout, windows move to the built-in display, and the same display comes back when you reconnect it.

## Features

- Toggle each external display from the menu bar
- Two global hotkeys: disconnect all external displays, connect all external displays
- Open at login
- Never disconnects the built-in display, and refuses to disconnect anything while the built-in display is not in use (for example with the lid closed), so you are never left without a screen

## Install

Download `NoSignal.zip` from the [latest release](https://github.com/ryotai25/NoSignal/releases/latest), unzip it, and move `NoSignal.app` to `/Applications`. The app is signed and notarized.

Or install it with [Homebrew](https://brew.sh):

```sh
brew tap ryotai25/tap
brew trust ryotai25/tap
brew install --cask nosignal
```

Supported on macOS 27 on Apple Silicon, the only setup it has been tested on. It may also run on macOS 13 or later, but other setups are not supported.

## Build from source

You need Xcode 26 or later (Swift 6). The command line tools alone are not enough: the build compiles the app icon with `actool`, which comes only with Xcode.

```sh
git clone https://github.com/ryotai25/NoSignal.git
cd NoSignal
make install
```

This builds `build/apps.noindex/NoSignal.app`, signs it ad hoc, and copies it to `/Applications`. To sign with your own certificate:

```sh
make install IDENTITY="Apple Development"
```

Other targets: `make app` (build only), `make run` (build and open a separate "NoSignal Dev" copy for development), `make notarize` (sign with Developer ID, notarize, and zip), `make clean`.

## Usage

Open NoSignal. A display icon appears in the menu bar.

- Click a display name to disconnect or connect it. A checkmark means connected
- **Disconnect All** / **Connect All** act on every external display
- **Settings…** sets the two hotkeys and Open at Login. The hotkeys are empty by default

If a disconnect is refused or fails, NoSignal beeps and writes the reason to the system log.

## Limitations

- NoSignal uses private macOS functions (`CGSConfigureDisplayEnabled`, `CGSGetDisplayList`). A macOS update can break it
- NoSignal does not try to keep a display disconnected across sleep, restart, or replugging the cable
- NoSignal can only reconnect displays it has seen connected

## License

[MIT](LICENSE)
