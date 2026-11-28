import QtQuick
import Quickshell.Io
import org.kde.kdeconnect as KDEConnect
import "ControlCenterModel.js" as Model

Item {
  id: root

  property string deviceId: ""
  readonly property var battery: detailsLoader.item ? detailsLoader.item.battery : null
  readonly property var connectivity: detailsLoader.item ? detailsLoader.item.connectivity : null
  property var addresses: []
  property string requestedDeviceId: ""
  property bool addressAvailable: false

  readonly property bool available: !!(battery && battery.hasBattery
    && battery.charge >= 0 && battery.charge <= 100)
  readonly property int charge: available ? Number(battery.charge) : -1
  readonly property bool charging: available && battery.isCharging
  readonly property string networkType: connectivity
    ? String(connectivity.cellularNetworkType || "").trim().slice(0, 40) : ""
  readonly property int networkStrength: connectivity ? connectivity.cellularNetworkStrength : -1
  readonly property string address: addressAvailable && addresses.length > 0 ? addresses[0] : ""

  function bindDevice() {
    detailsLoader.active = false
    detailsLoader.active = deviceId !== ""
    addresses = []
    addressAvailable = false
    refreshAddress()
  }

  function refreshAddress() {
    if (!/^[A-Za-z0-9_-]{1,128}$/.test(deviceId) || addressProcess.running) return
    requestedDeviceId = deviceId
    addressProcess.command = ["timeout", "4", "busctl", "--user", "--json=short",
      "get-property", "org.kde.kdeconnect", "/modules/kdeconnect/devices/" + deviceId,
      "org.kde.kdeconnect.device", "reachableAddresses"]
    addressProcess.running = true
  }

  Component.onCompleted: bindDevice()
  onDeviceIdChanged: bindDevice()

  Loader {
    id: detailsLoader
    active: false
    sourceComponent: Item {
      id: details
      readonly property var device: KDEConnect.DeviceDbusInterfaceFactory.create(root.deviceId)
      readonly property var battery: batteryChecker.available
        ? KDEConnect.DeviceBatteryDbusInterfaceFactory.create(device.id()) : null
      readonly property var connectivity: connectivityChecker.available
        ? KDEConnect.DeviceConnectivityReportDbusInterfaceFactory.create(device.id()) : null

      KDEConnect.PluginChecker {
        id: batteryChecker
        pluginName: "battery"
        device: details.device
      }

      KDEConnect.PluginChecker {
        id: connectivityChecker
        pluginName: "connectivity_report"
        device: details.device
      }
    }
  }

  Process {
    id: addressProcess
    stdout: StdioCollector { id: addressOutput; waitForEnd: true }
    onExited: function(exitCode) {
      if (root.requestedDeviceId !== root.deviceId) {
        Qt.callLater(root.refreshAddress)
        return
      }
      var result = exitCode === 0 ? Model.phoneAddresses(addressOutput.text) : null
      root.addressAvailable = result !== null
      root.addresses = result === null ? [] : result
    }
    function onErrorOccurred(error) {
      root.addressAvailable = false
      root.addresses = []
    }
  }

  Timer {
    interval: 15000
    running: root.deviceId !== ""
    repeat: true
    onTriggered: root.refreshAddress()
  }
}
