# Control Center

An Omarchy bar widget that opens a right-edge control drawer on the monitor
where it was clicked. The grouped layout brings together quick settings,
per-display brightness, audio output and volume, phone actions, VPN profiles,
and recent notifications. “View all” expands notification history across the
drawer canvas, inspired by Windows Notification Center while following Omarchy's
theme. Colors, spacing, typography, and corner rounding follow the active
Omarchy theme and shell style tokens.

Controls use the installed Omarchy shell APIs and local commands; the plugin
does not start a second shell process. VPN profiles are read from
NetworkManager, and phone status/actions use KDE Connect when it is installed.

## Contributor guidance

See [.agents/skills/omarchy-plugin-dev/SKILL.md](./.agents/skills/omarchy-plugin-dev/SKILL.md)
for the project-specific plugin workflow and references.

## Install

Copy this folder to
`~/.config/omarchy/plugins/io.github.aadityapageni.control-center/`, then
validate and enable the plugin:

```sh
omarchy plugin validate ~/.config/omarchy/plugins/io.github.aadityapageni.control-center
omarchy plugin enable io.github.aadityapageni.control-center
omarchy bar put io.github.aadityapageni.control-center --section right
```

The shell watches plugin files and reloads them automatically. To remove the
widget, disable it with
`omarchy plugin disable io.github.aadityapageni.control-center`. If its entry
remains in the bar layout, remove only that entry from `shell.json`.

## Controls

- Wi-Fi and Bluetooth show their live radio state; Night Light and Do Not
  Disturb use Omarchy's commands and saved state.
- Each detected display gets its own brightness slider. Unsupported displays
  report that brightness is unavailable.
- Audio controls adjust volume, mute state, and the selected output device.
- VPN and WireGuard profiles discovered by NetworkManager can be connected or
  disconnected. Their available types depend on installed NetworkManager
  plugins.
- KDE Connect devices show pairing/availability status and offer Ping, Ring,
  and Lock actions when connected. The phone card shows its battery level
  when KDE Connect's battery plugin provides one.
- The drawer footer shows the laptop battery level and charging state through
  UPower. Missing battery readings are reported as unavailable; no values are
  estimated.
- Recent notifications are read from Omarchy's local notification history and
  rendered as plain text; “View all” opens the full history in the drawer.
- Failed commands, invalid notification history, and unavailable services are
  reported in the panel.

English strings are in `i18n/en.json`; Omarchy's translation loader falls back
to English for languages without a plugin catalog yet.
