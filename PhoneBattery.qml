import QtQuick
import org.kde.kdeconnect as KDEConnect

Item {
  id: root

  property string deviceId: ""
  property var device: null
  property var battery: null

  readonly property bool available: !!(battery && battery.hasBattery
    && battery.charge >= 0 && battery.charge <= 100)
  readonly property int charge: available ? Number(battery.charge) : -1
  readonly property bool charging: available && battery.isCharging

  function bindDevice() {
    battery = null
    device = deviceId === ""
      ? null
      : KDEConnect.DeviceDbusInterfaceFactory.create(deviceId)
    refreshBattery()
  }

  function refreshBattery() {
    if (device && pluginChecker.available)
      battery = KDEConnect.DeviceBatteryDbusInterfaceFactory.create(device.id())
    else
      battery = null
  }

  Component.onCompleted: bindDevice()
  onDeviceIdChanged: bindDevice()

  KDEConnect.PluginChecker {
    id: pluginChecker
    pluginName: "battery"
    device: root.device
    onAvailableChanged: root.refreshBattery()
  }
}
