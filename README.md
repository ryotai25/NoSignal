# NoSignal

Logically disconnects external displays on macOS. Hotkeys included.

NoSignal is a menu bar app that turns an external display off for macOS without unplugging the cable: the display leaves the desktop layout, windows move to the built-in display, and the same display comes back when you reconnect it.

## Features

- Toggle each external display from the menu bar
- Two global hotkeys: disconnect all external displays, connect all external displays
- Open at login
- Optional config file (`~/.config/nosignal/config.toml`) for keeping the settings in dotfiles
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

Other targets: `make app` (build only), `make run` (build and open a separate "NoSignal Dev" copy for development), `make notarize` (sign with Developer ID, notarize, and zip), `make clean`. `swift test` runs the tests of the config file, of the rule that decides when disconnecting is safe, and of the rule that drops old IDs of a monitor from the list.

## Usage

Open NoSignal. A display icon appears in the menu bar.

- Click a display name to disconnect or connect it. A checkmark means connected
- **Disconnect All** / **Connect All** act on every external display
- **Settings…** sets the two hotkeys and Open at Login. The hotkeys are empty by default

If a disconnect is refused or fails, NoSignal beeps and writes the reason to the system log.

If you hide the menu bar icon (System Settings › Menu Bar), open NoSignal again from Finder, Spotlight or a launcher, or run `open -a NoSignal`, while it is running. That shows the Settings window, which has a **Quit** button (⌘Q).

## Command line

The app's executable also works as a command line tool, for scripts and launchers. It does not need the app to be running:

```sh
alias nosignal=/Applications/NoSignal.app/Contents/MacOS/NoSignal
nosignal list                      # ID, connected or disconnected, and name of each external display
nosignal disconnect                # all external displays
nosignal disconnect "PHL 258B6QU"  # a display by its name or ID
nosignal connect                   # all external displays
```

It follows the same rules as the menu, and exits 1 when a display is not found or a disconnect is refused or fails. Like the menu, it can only reconnect displays NoSignal has seen connected.

## Config file

Instead of the Settings window, you can keep the settings in a file, for example in your dotfiles. NoSignal reads `~/.config/nosignal/config.toml` (or `$XDG_CONFIG_HOME/nosignal/config.toml` when `XDG_CONFIG_HOME` is set in NoSignal's environment, which apps opened from the Dock or at login usually do not have):

```toml
disconnect = "ctrl+opt+d"
connect = "ctrl+opt+c"
launch_at_login = true
```

- `disconnect`, `connect`: a hotkey in quotes. Write modifiers first and one key last, joined by `+`. Case and spaces do not matter. `""` or `"none"` sets no hotkey
- `launch_at_login`: `true` or `false`, without quotes

The file is [TOML](https://toml.io/), so `#` starts a comment and strings can use `"..."` or `'...'`. Every setting goes at the top level.

Modifiers: `ctrl` (`control`, `⌃`), `opt` (`option`, `alt`, `⌥`), `shift` (`⇧`), `cmd` (`command`, `⌘`). A hotkey needs `ctrl`, `opt` or `cmd`, except a function key alone. A hotkey that is already an enabled macOS shortcut (System Settings › Keyboard › Keyboard Shortcuts) is refused, as in the Settings window. Other apps' hotkeys cannot be checked: macOS gives no way to see them.

Keys: `a`–`z`, `0`–`9`, `f1`–`f20`, `space`, `return` (`enter`), `tab`, `escape` (`esc`), `delete` (`backspace`), `forwarddelete`, `left`, `right`, `up`, `down`, `home`, `end`, `pageup`, `pagedown`, and `minus` (`-`), `equal` (`=`), `leftbracket` (`[`), `rightbracket` (`]`), `backslash` (`\`, written `"\\"` or `'\'`), `semicolon` (`;`), `quote` (`'`), `comma` (`,`), `period` (`.`), `slash` (`/`), `grave` (`` ` ``). Keys name positions on a US keyboard, so on another layout a punctuation key may be labeled differently.

How it behaves:

- NoSignal reads the file at launch and again whenever it changes, including when it is a symlink and the symlink or the file it points to is replaced
- A setting in the file wins. The Settings window still shows it, dimmed, with the note "configured by config.toml", and does not let you change it. A setting the file leaves out stays in the Settings window's hands
- `launch_at_login` is applied at every launch and every change of the file, so removing NoSignal from System Settings › General › Login Items lasts until the next launch. Switching it off there is respected: NoSignal does not turn it back on, and the Settings window says the two differ
- Without the file, the Settings window manages everything. Removing the file keeps the last values the file applied
- A mistake never stops NoSignal. The menu bar icon gets a warning badge, and the menu and the Settings window list each problem with its line number. A file that is not valid TOML applies nothing until it is fixed. In a valid file, a setting with a bad value keeps its current value and the other settings still apply
- The development copy that `make run` builds reads `nosignal-dev/config.toml` instead

## Limitations

- NoSignal uses private macOS functions (`CGSConfigureDisplayEnabled`, `CGSGetDisplayList`). A macOS update can break it
- NoSignal does not try to keep a display disconnected across sleep, restart, or replugging the cable
- NoSignal can only reconnect displays it has seen connected
- NoSignal disconnects displays only while the built-in display is in use, so it does nothing on a Mac without one (such as a Mac mini) or on a Mac laptop with the lid closed

## License

[MIT](LICENSE)
