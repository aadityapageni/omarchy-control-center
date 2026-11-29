import QtQuick 2.15
import QtTest 1.2
import "../ControlCenterModel.js" as Model

TestCase {
  name: "ControlCenterModel"

  property list<QtObject> playerList: [
    QtObject { property string dbusName: "org.mpris.MediaPlayer2.firefox.instance_1" },
    QtObject { property string dbusName: "org.mpris.MediaPlayer2.vlc" },
    QtObject { property string dbusName: "org.mpris.MediaPlayer2.vlc.instance123" }
  ]

  property list<QtObject> wifiList: [
    QtObject { property string name: "weak"; property real signalStrength: 0.2 },
    QtObject { property string name: "strong"; property real signalStrength: 0.8 }
  ]
  property var sortedWifiList: Model.sortedWifiNetworks(wifiList)

  function test_nepali_date_month_and_year_boundaries() {
    compare(Model.nepaliDate(new Date(2023, 3, 13)), "")
    compare(Model.nepaliDate(new Date(2023, 3, 14)), "२०८० बैशाख १")
    compare(Model.nepaliDate(new Date(2026, 3, 13)), "२०८२ चैत ३०")
    compare(Model.nepaliDate(new Date(2026, 3, 14)), "२०८३ बैशाख १")
    compare(Model.nepaliDate(new Date(2026, 9, 18)), "२०८३ कात्तिक १")
    compare(Model.nepaliDate(new Date(2026, 10, 19)), "२०८३ मंसिर ३")
    compare(Model.nepaliDate(new Date(2026, 10, 29)), "२०८३ मंसिर १३")
    compare(Model.nepaliDate(new Date(2026, 11, 16)), "२०८३ पुस १")
    compare(Model.nepaliDate(new Date(2030, 3, 13)), "२०८६ चैत ३०")
    compare(Model.nepaliDate(new Date(2030, 3, 14)), "")
    compare(Model.nepaliDate(new Date(2040, 0, 1)), "")
    compare(Model.nepaliDate(new Date(NaN)), "")
  }

  function test_wifi_signal_percent() {
    compare(Model.wifiSignalPercent(0), 0)
    compare(Model.wifiSignalPercent(0.876), 88)
    compare(Model.wifiSignalPercent(2), 100)
    compare(Model.wifiSignalPercent(-1), 0)
    compare(Model.wifiSignalPercent(undefined), null)
    compare(Model.wifiSignalPercent(null), null)
    compare(Model.wifiSignalPercent(NaN), null)
    compare(Model.wifiSignalPercent(Infinity), null)
  }

  function test_wifi_networks_sorted_by_strength() {
    var weak = { name: "weak", signalStrength: 0.2, connected: true }
    var strong = { name: "strong", signalStrength: 0.9 }
    var close = { name: "close", signalStrength: 0.896 }
    var equal = { name: "equal", signalStrength: 0.2 }
    var unknown = { name: "unknown" }
    var invalid = { name: "invalid", signalStrength: NaN }
    var networks = [weak, unknown, strong, equal, close, invalid]
    compare(Model.sortedWifiNetworks(networks), [strong, close, weak, equal, unknown, invalid])
    compare(networks, [weak, unknown, strong, equal, close, invalid])
    compare(Model.sortedWifiNetworks([]), [])

    compare(sortedWifiList[0].name, "strong")
    wifiList[0].signalStrength = 0.95
    tryCompare(sortedWifiList[0], "name", "weak")
    wifiList[0].signalStrength = 0.2
    tryCompare(sortedWifiList[0], "name", "strong")
  }

  function test_cleared_notifications_leave_new_history_visible() {
    var history = Model.notificationHistory(JSON.stringify([
      { key: "first", closed_ts: 3, summary: "New" },
      { key: "first", closed_ts: 1, summary: "Old" },
      { key: "second", closed_ts: 2, summary: "Second" }
    ]))
    var cleared = Model.clearedNotifications('[{"key":"first","closed_ts":1},{"key":"second","closed_ts":2}]')
    compare(Model.visibleNotifications(history, cleared).map(function(row) { return row.summary }), ["New"])
    compare(Model.clearedNotifications("invalid"), null)
    compare(Model.clearedNotifications('[{"key":"first","closed_ts":"bad"}]'), null)
    compare(Model.notificationHistory("invalid"), null)
  }

  function test_tailscale_state_and_commands() {
    compare(Model.tailscaleState('{"BackendState":"Running"}'), "Running")
    compare(Model.tailscaleState('{"BackendState":"Stopped"}'), "Stopped")
    compare(Model.tailscaleState("{}"), null)
    compare(Model.tailscaleState("invalid"), null)
    compare(Model.tailscaleState("", 127), "Unavailable")
    compare(Model.tailscaleState('{"BackendState":"Running"}', 1), null)
    compare(Model.tailscaleState('{"BackendState":"Running"}', 0), "Running")
    compare(Model.tailscaleCommand("Unavailable"), null)
    compare(Model.tailscaleCommand("Running"), ["timeout", "15", "tailscale", "down"])
    compare(Model.tailscaleCommand("Stopped"), ["timeout", "15", "tailscale", "up"])
    compare(Model.tailscaleCommand("NeedsLogin"), ["timeout", "15", "tailscale", "up"])
    compare(Model.tailscaleCommand("Starting"), null)
  }

  function test_connected_vpn_name() {
    compare(Model.connectedVpnName([]), "")
    compare(Model.connectedVpnName([{ name: "Office", connected: false }]), "")
    compare(Model.connectedVpnName([
      { name: "Office", connected: false },
      { name: "Private VPN", connected: true },
      { name: "Other", connected: true }
    ]), "Private VPN")
  }

  function test_monitor_layout_positions_and_scaled_dimensions() {
    var laptop = { name: "eDP-1", disabled: false, width: 1920, height: 1200,
      scale: 1.5, transform: 0, x: 0, y: 0, mirrorOf: "none" }
    var hdmi = { name: "HDMI-A-2", disabled: false, width: 1920, height: 1080,
      scale: 1, transform: 1, x: 1280, y: 0, mirrorOf: "none" }
    var snapshot = Model.monitorLayoutSnapshot(JSON.stringify([laptop, hdmi]))
    compare(Model.monitorLayoutCurrent(snapshot), "right")
    compare(Model.monitorLayoutCommands(snapshot, "right")[2],
      ["hyprctl", "eval", 'hl.monitor({ output = "HDMI-A-2", position = "1280x0" })'])
    compare(Model.monitorLayoutCommands(snapshot, "left")[1],
      ["hyprctl", "eval", 'hl.monitor({ output = "eDP-1", position = "1080x0" })'])
    compare(Model.monitorLayoutCommands(snapshot, "above")[1],
      ["hyprctl", "eval", 'hl.monitor({ output = "eDP-1", position = "0x1920" })'])
    compare(Model.monitorLayoutCommands(snapshot, "monitor"),
      [["hyprctl", "eval", 'hl.monitor({ output = "eDP-1", disabled = true })']])
    compare(Model.monitorLayoutCommands(snapshot, "laptop"),
      [["hyprctl", "eval", 'hl.monitor({ output = "HDMI-A-2", disabled = true })']])
    var other = { name: "DP-1", disabled: false, width: 2560, height: 1440,
      scale: 1, transform: 0, x: 0, y: 0 }
    var withOther = Model.monitorLayoutSnapshot(JSON.stringify([laptop, hdmi, other]))
    var commands = Model.monitorLayoutCommands(withOther, "left")
    compare(commands[1],
      ["hyprctl", "eval", 'hl.monitor({ output = "eDP-1", position = "3640x0" })'])
    compare(commands[2],
      ["hyprctl", "eval", 'hl.monitor({ output = "HDMI-A-2", position = "2560x0" })'])
    hdmi.disabled = true
    snapshot = Model.monitorLayoutSnapshot(JSON.stringify([laptop, hdmi]))
    compare(Model.monitorLayoutCurrent(snapshot), "laptop")
    compare(Model.monitorLayoutEnableCommands(snapshot, "monitor"), [
      ["hyprctl", "eval", 'hl.monitor({ output = "HDMI-A-2", position = "1312x0" })'],
      ["hyprctl", "eval", 'hl.monitor({ output = "HDMI-A-2", disabled = false })']
    ])
    compare(Model.monitorLayoutCommands(snapshot, "monitor"), null)
  }

  function test_monitor_layout_rejects_ambiguous_or_unsafe_outputs() {
    var laptop = { name: "eDP-1", disabled: false, width: 1920, height: 1080,
      scale: 1, transform: 0, x: 0, y: 0, mirrorOf: "none" }
    var hdmi = { name: "HDMI-A-1", disabled: false, width: 1920, height: 1080,
      scale: 1, transform: 0, x: 1920, y: 0, mirrorOf: "none" }
    compare(Model.monitorLayoutSnapshot("bad"), null)
    compare(Model.monitorLayoutCommands(Model.monitorLayoutSnapshot(JSON.stringify(
      [laptop, hdmi, { name: "HDMI-A-2" }])), "right"), null)
    hdmi.mirrorOf = "eDP-1"
    compare(Model.monitorLayoutCommands(Model.monitorLayoutSnapshot(JSON.stringify([laptop, hdmi])), "left"), null)
    laptop.name = 'eDP-1";bad'
    compare(Model.monitorLayoutCommands(Model.monitorLayoutSnapshot(JSON.stringify([laptop, hdmi])), "monitor"), null)
  }

  function test_monitor_manager_profile_uses_connected_outputs() {
    var laptop = { name: "eDP-1", disabled: false, mirrorOf: "none" }
    var hdmi = { name: "HDMI-A-9", disabled: false, mirrorOf: "none" }
    var snapshot = Model.monitorLayoutSnapshot(JSON.stringify([laptop, hdmi]))
    var profile = { name: "old", exec: "do-not-run", outputs: [
      { name: "eDP-1", enabled: true, width: 1920, height: 1200, scale: 1, transform: 0 },
      { name: "HDMI-A-9", enabled: true, width: 1920, height: 1080, scale: 1, transform: 0 },
      { name: "DP-1", enabled: true, width: 2560, height: 1440, scale: 1, transform: 0, x: 0, y: 0 }
    ] }
    var result = Model.monitorLayoutProfile(snapshot, profile, "above")
    compare(result.outputs[0].x, 2560)
    compare(result.outputs[0].y, 1080)
    compare(result.outputs[1].x, 2560)
    compare(result.outputs[1].y, 0)
    compare(result.outputs[2].x, 0)
    compare(result.exec, "")
    compare(Model.monitorLayoutProfile(snapshot, result, "monitor").outputs[0].enabled, false)
    compare(Model.monitorLayoutProfile(snapshot, result, "laptop").outputs[1].enabled, false)
    result.outputs[1].name = "HDMI-A-1"
    compare(Model.monitorLayoutProfile(snapshot, result, "above"), null)
  }

  function test_audio_streams_and_mute() {
    var json = JSON.stringify([
      { index: 1, mute: false, corked: false, properties: { "application.name": "Zen", "media.name": "First video" } },
      { index: 2, mute: true, corked: true, properties: { "application.name": "Zen", "media.name": "Paused" } },
      { index: 3, mute: false, corked: false, properties: { "application.name": "Zen", "media.name": "Second video" } }
    ])
    compare(Model.audioStreams(json), [
      { id: 1, muted: false, playing: true, application: "Zen", title: "First video" },
      { id: 3, muted: false, playing: true, application: "Zen", title: "Second video" },
      { id: 2, muted: true, playing: false, application: "Zen", title: "Paused" }
    ])
    compare(Model.audioStreams("invalid"), null)
    compare(Model.audioStreams("{}"), null)
    compare(Model.streamMuteCommand(42, true), ["timeout", "3", "pactl", "set-sink-input-mute", "42", "1"])
    compare(Model.streamMuteCommand(42, false), ["timeout", "3", "pactl", "set-sink-input-mute", "42", "0"])
    compare(Model.streamMuteCommand(-1, true), null)
    compare(Model.streamMuteCommand("42", true), null)
  }

  function test_player_mute_only_matches_an_unambiguous_stream() {
    var player = { identity: "Mozilla zen", trackTitle: "Example video" }
    var match = { id: 8, application: "Zen", title: "Example video - YouTube" }
    var other = { id: 9, application: "Zen", title: "Different video" }
    compare(Model.streamForPlayer(player, [match, other]), match)
    compare(Model.streamForPlayer(player, [match, match]), null)
    compare(Model.streamForPlayer(player, [{ application: "Other", title: "Example video" }]), null)
    compare(Model.streamForPlayer({ identity: "Zen", trackTitle: "" }, [match]), null)
    compare(Model.unmatchedAudioStreams([player], [match, other]), [other])
    compare(Model.unmatchedAudioStreams([player], [match, match]), [match, match])
    compare(Model.unmatchedAudioStreams([
      { dbusName: "org.mpris.MediaPlayer2.playerctld", identity: "Mozilla zen", trackTitle: "Example video" }
    ], [match]), [match])
  }

  function test_media_browser_prefers_playing_source_and_keeps_other_apps() {
    var pausedPlayer = { dbusName: "org.mpris.MediaPlayer2.firefox.instance1",
      identity: "Firefox", trackTitle: "Paused tab", isPlaying: false }
    var playingPlayer = { dbusName: "org.mpris.MediaPlayer2.firefox.instance2",
      identity: "Firefox", trackTitle: "Playing tab", isPlaying: true }
    var music = { identity: "Spotify", trackTitle: "Song", isPlaying: true }
    var streams = [
      { id: 1, application: "Firefox", title: "Playing tab", playing: true },
      { id: 2, application: "Firefox", title: "Another tab", playing: false },
      { id: 3, application: "Zen", title: "Zen tab", playing: true }
    ]
    var cards = Model.mediaCards([pausedPlayer, playingPlayer, music], streams)
    compare(cards.length, 3)
    compare(cards[0].player, playingPlayer)
    compare(cards[0].stream.id, 1)
    compare(cards[1].player, music)
    compare(cards[2].stream.id, 3)
    playingPlayer.isPlaying = false
    streams[1].playing = true
    cards = Model.mediaCards([pausedPlayer, playingPlayer, music], streams)
    compare(cards[0].stream.id, 2)
    compare(cards[0].player, null)
    compare(Model.mediaBrowserKey("zen-bin"), "zen")
    compare(Model.mediaBrowserKey("Google Chrome"), "chrome")
    compare(Model.mediaBrowserKey("zenity"), "")
    var zen = { identity: "Mozilla zen", dbusName: "org.mpris.MediaPlayer2.firefox.instance1",
      trackTitle: "Video", isPlaying: true }
    var spotify = { identity: "Spotify", trackTitle: "Song", isPlaying: false }
    cards = Model.mediaCards([zen, spotify], [
      { id: 4, application: "Zen", browser: "zen", title: "Another tab", playing: true },
      { id: 5, application: "Spotify", title: "Spotify", playing: false }
    ])
    compare(cards.length, 2)
    compare(cards[0].player, zen)
    compare(cards[1].player, spotify)
    compare(cards[1].stream.id, 5)
    cards = Model.mediaCards([spotify, spotify], [
      { id: 5, application: "Spotify", title: "Spotify", playing: false }
    ])
    compare(cards.length, 3)
    compare(cards[0].stream, null)
  }

  function test_media_vlc_alias_does_not_duplicate_instances() {
    var alias = { dbusName: "org.mpris.MediaPlayer2.vlc" }
    var first = { dbusName: "org.mpris.MediaPlayer2.vlc.instance123" }
    var second = { dbusName: "org.mpris.MediaPlayer2.vlc.instance456" }
    var other = { dbusName: "org.mpris.MediaPlayer2.firefox.instance_1" }
    compare(Model.uniqueMediaPlayers([alias, first, second, other]), [first, second, other])
    compare(Model.uniqueMediaPlayers([alias, other]), [alias, other])
    verify(!Array.isArray(playerList))
    var result = Model.uniqueMediaPlayers(playerList)
    compare(result.length, 2)
    compare(result[0].dbusName, playerList[0].dbusName)
    compare(result[1].dbusName, playerList[2].dbusName)
  }

  function test_brightness_uses_omarchy_command_and_clamps() {
    compare(Model.brightnessCommand("eDP-1", 142), [
      "omarchy", "brightness", "display", "--no-osd", "--monitor", "eDP-1", "100%"
    ])
    compare(Model.brightnessCommand("", 50), null)
  }

  function test_volume_slider_maps_percent_to_pipewire_range() {
    compare(Model.volumeFromPercent(65), 0.65)
    compare(Model.volumeFromPercent(-5), 0)
    compare(Model.volumeFromPercent(120), 1)
  }

  function test_wifi_choice_accounts_for_known_and_protected_networks() {
    compare(Model.wifiAction({ connected: false, known: false, security: 4 }, 10, 9), "credentials")
    compare(Model.wifiAction({ connected: false, known: true, security: 4 }, 10, 9), "connect")
    compare(Model.wifiAction({ connected: false, known: false, security: 10 }, 10, 9), "connect")
    compare(Model.wifiAction({ connected: true, known: true, security: 4 }, 10, 9), "disconnect")
  }

  function test_bluetooth_choice_pairs_connects_and_disconnects() {
    compare(Model.bluetoothAction({ connected: false, paired: false }), "pair")
    compare(Model.bluetoothAction({ connected: false, paired: true }), "connect")
    compare(Model.bluetoothAction({ connected: true, paired: true }), "disconnect")
  }

  function test_remaining_battery_time_uses_reported_seconds() {
    compare(Model.remainingBatteryTime(3661), { hours: 1, minutes: 2 })
    compare(Model.remainingBatteryTime(0), null)
    compare(Model.remainingBatteryTime("unknown"), null)
  }

  function test_battery_holding_and_actual_charging() {
    var charging = 1, pending = 2, full = 3
    var battery = { isPresent: true, state: pending, percentage: 0.79, changeRate: 0 }
    verify(Model.batteryIsHolding(battery, false, charging, pending, full))
    verify(!Model.batteryIsHolding(battery, true, charging, pending, full))
    battery.state = charging
    verify(Model.batteryIsHolding(battery, false, charging, pending, full))
    battery.changeRate = 8
    verify(!Model.batteryIsHolding(battery, false, charging, pending, full))
    battery.state = full
    verify(Model.batteryIsHolding(battery, false, charging, pending, full))
    battery.percentage = 1
    verify(!Model.batteryIsHolding(battery, false, charging, pending, full))
  }

  function test_available_power_profiles() {
    compare(Model.powerProfiles("power-saver\t0\nbalanced\t1\nperformance\t0\n"), {
      profiles: ["power-saver", "balanced", "performance"], active: "balanced"
    })
    compare(Model.powerProfiles("balanced\t1\nperformance\t1\n"), null)
    compare(Model.powerProfiles("balanced\t0\n"), null)
    compare(Model.powerProfiles("unexpected\t1\n"), null)
    compare(Model.powerProfiles(""), null)
  }

  function test_kdeconnect_parser_accepts_installed_cli_output() {
    var rows = Model.parseKdeConnectDevices(
      "7f1e91bc_1005_44a6_85ed_f8768083e938 Xiaomi 12 Pro\n"
      + "c7d81bc915e44d698f0caf6be8ceee85 Galaxy A17 5G\n"
    )
    compare(rows.length, 2)
    compare(rows[0].name, "Xiaomi 12 Pro")
    compare(rows[1].id, "c7d81bc915e44d698f0caf6be8ceee85")
    compare(Model.parseKdeConnectDevices("device-id: Pixel"), [{ id: "device-id", name: "Pixel" }])
  }

  function test_phone_addresses_are_device_specific_and_validated() {
    compare(Model.phoneAddresses('{"type":"as","data":["fe80::1%wlan0","::ffff:192.168.1.9"]}'),
      ["192.168.1.9", "fe80::1%wlan0"])
    compare(Model.phoneAddresses('{"type":"as","data":[]}'), [])
    compare(Model.phoneAddresses('{"type":"s","data":"invalid"}'), null)
    compare(Model.phoneAddresses('{"type":"as","data":["not an address"]}'), null)
    compare(Model.phoneAddresses("invalid"), null)
  }

  function test_paired_phone_names_from_dbus() {
    compare(Model.parseKdeConnectDeviceNames('{"type":"a{ss}","data":[{"phone_1":"Phone"}]}'),
      [{ id: "phone_1", name: "Phone" }])
    compare(Model.parseKdeConnectDeviceNames('{"type":"a{ss}","data":[{}]}'), [])
    compare(Model.parseKdeConnectDeviceNames('{"type":"a{ss}","data":[{"bad/id":"Phone"}]}'), null)
    compare(Model.parseKdeConnectDeviceNames('{"type":"as","data":[]}'), null)
  }

  function test_phone_merge_preserves_reachability_and_pairing() {
    compare(Model.mergePhoneDevices(
      [{ id: "paired", name: "Paired phone" }],
      [{ id: "paired", name: "Paired phone" }, { id: "new", name: "Available phone" }]
    ), [
      { id: "paired", name: "Paired phone", available: true, paired: true },
      { id: "new", name: "Available phone", available: true, paired: false }
    ])
  }

  function test_adb_parser_returns_only_authorized_devices() {
    var rows = Model.parseAdbDevices(
      "List of devices attached\nserial-1 device usb:1-1 model:Pixel_8\n"
      + "serial-2 unauthorized usb:1-2 model:Galaxy_S\n"
    )
    compare(rows.length, 1)
    compare(rows[0].serial, "serial-1")
    compare(rows[0].name, "Pixel 8")
  }

  function test_phone_lock_matches_address_and_checks_keyguard() {
    var ip = "1: lo inet 127.0.0.1/8\n2: wlan0 inet 192.0.2.12/24 brd 192.0.2.255\n"
    verify(Model.adbHasPhoneAddress(ip, ["192.0.2.12"]))
    verify(!Model.adbHasPhoneAddress(ip, ["192.0.2.1"]))
    verify(!Model.adbHasPhoneAddress(ip, ["127.0.0.1"]))
    verify(!Model.adbHasPhoneAddress("inet 192.0.2.12x24", ["192.0.2.12"]))
    verify(Model.adbKeyguardShowing("isKeyguardShowing=true"))
    verify(Model.adbKeyguardShowing("mShowingLockscreen=true"))
    verify(!Model.adbKeyguardShowing("mShowingLockscreen=true isKeyguardShowing=false"))
    verify(!Model.adbKeyguardShowing("isKeyguardShowing=false"))
    verify(!Model.adbKeyguardShowing(""))
  }

  function test_wireless_targets_come_from_kde_connect_peers() {
    var peers = Model.parseKdeConnectPeers(
      "ESTAB 0 0 [::ffff:192.168.1.73]:1716 [::ffff:192.168.1.183]:47742 users:((\"kdeconnectd\",pid=1,fd=4))\n"
      + "ESTAB 0 0 192.168.1.73:44162 192.168.1.64:1716 users:((\"kdeconnectd\",pid=1,fd=5))\n"
      + "ESTAB 0 0 192.168.1.73:1 192.168.1.9:2 users:((\"firefox\",pid=2,fd=6))\n"
      + "ESTAB 0 0 192.168.1.73:3 192.168.1.64:4 users:((\"kdeconnectd\",pid=1,fd=7))\n")
    compare(peers, ["192.168.1.183", "192.168.1.64"])
    var mdns = Model.parseAdbMdns(
      "List of discovered mdns services\nadb-X\t_adb-tls-connect._tcp\t192.168.1.64:37123\n"
      + "adb-Y\t_adb._tcp\t192.168.1.200:5555\nadb-Z\t_adb-tls-connect._tcp\t192.168.1.201:40000\n")
    compare(mdns.length, 3)
    compare(Model.wirelessAdbTargets(peers, mdns), [
      "192.168.1.64:37123", "192.168.1.183:5555", "192.168.1.64:5555"
    ])
    compare(Model.wirelessAdbTargets([], mdns), [
      "192.168.1.64:37123", "192.168.1.201:40000"
    ])
  }

  function test_adb_connect_output_is_classified() {
    verify(Model.adbConnectSucceeded("connected to 192.168.1.64:5555\n"))
    verify(Model.adbConnectSucceeded("already connected to 192.168.1.64:5555"))
    verify(!Model.adbConnectSucceeded("failed to connect to '192.168.1.64:5555'"))
  }

  function test_adb_approval_prompt_is_detected() {
    verify(Model.adbNeedsApproval("failed to authenticate to 192.168.1.184:5555"))
    verify(!Model.adbNeedsApproval("failed to connect to '192.168.1.64:5555'"))
  }

  function test_adb_device_state_is_read_per_serial() {
    var raw = "List of devices attached\n10.0.0.2:5555\tunauthorized\n10.0.0.3:5555\tdevice\n"
    compare(Model.adbDeviceState(raw, "10.0.0.2:5555"), "unauthorized")
    compare(Model.adbDeviceState(raw, "10.0.0.3:5555"), "device")
    compare(Model.adbDeviceState(raw, "10.0.0.9:5555"), "")
  }

  function test_adb_pairing_endpoint_and_result_are_parsed() {
    compare(Model.parseAdbPairing(
      "x\t_adb-tls-connect._tcp\t10.0.0.5:4000\ny\t_adb-tls-pairing._tcp\t10.0.0.5:41234\n"), "10.0.0.5:41234")
    compare(Model.parseAdbPairing("nothing here"), null)
    verify(Model.adbPairSucceeded("Successfully paired to 10.0.0.5:41234 [guid=adb-x]"))
    verify(!Model.adbPairSucceeded("Failed: Wrong password or connection was dropped."))
    verify(Model.isAdbEndpoint("10.0.0.5:41234"))
    verify(!Model.isAdbEndpoint("10.0.0.5; rm"))
  }
}
