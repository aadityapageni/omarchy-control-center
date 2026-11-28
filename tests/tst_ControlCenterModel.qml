import QtQuick 2.15
import QtTest 1.2
import "../ControlCenterModel.js" as Model

TestCase {
  name: "ControlCenterModel"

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
}
