# Control Center

A compact Omarchy bar widget for quick Wi-Fi, Bluetooth, audio, Night Light,
and Do Not Disturb controls. It uses Omarchy's Quickshell APIs and commands
and does not start a second shell process.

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

- Wi-Fi and Bluetooth show their live radio state.
- Audio adjusts the current output volume and mute state.
- Night Light and Do Not Disturb read the saved Omarchy state and use the
  corresponding Omarchy toggle commands.
- Failed commands and unreadable status are reported in the panel.

English strings are in `i18n/en.json`; Omarchy's translation loader falls back
to English for languages without a plugin catalog yet.
