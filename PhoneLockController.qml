import QtQuick
import Quickshell.Io
import "ControlCenterModel.js" as Model

Item {
  id: root

  property string deviceId: ""
  property string phase: ""
  property var addresses: []
  property var devices: []
  property var matches: []
  property int index: 0
  property string serial: ""

  readonly property bool busy: phase !== ""
  signal finished(string messageKey)

  function start(id) {
    if (busy || !/^[A-Za-z0-9_-]{1,128}$/.test(id)) return
    deviceId = id
    run("capability", ["timeout", "4", "busctl", "--user", "call", "org.kde.kdeconnect",
      "/modules/kdeconnect/devices/" + id, "org.kde.kdeconnect.device",
      "hasPlugin", "s", "kdeconnect_lockdevice"])
  }

  function run(nextPhase, command) {
    phase = nextPhase
    process.command = command
    watchdog.restart()
    process.running = true
  }

  function finish(messageKey) {
    watchdog.stop()
    phase = ""
    finished(messageKey)
  }

  function checkNextDevice() {
    if (index >= devices.length) {
      if (matches.length !== 1) {
        finish(matches.length > 1 ? "phone.lockAdbAmbiguous" : "phone.lockAdbUnavailable")
        return
      }
      serial = matches[0]
      run("sleep", ["timeout", "5", "adb", "-s", serial, "shell", "input", "keyevent", "KEYCODE_SLEEP"])
      return
    }
    run("deviceAddress", ["timeout", "5", "adb", "-s", devices[index].serial,
      "shell", "ip", "-o", "-4", "addr", "show"])
  }

  Timer {
    id: watchdog
    interval: 7000
    onTriggered: {
      console.warn("Phone lock process timed out during " + root.phase)
      var key = root.phase === "verify" ? "phone.lockUnverified" : "phone.lockFailed"
      root.finish(key)
      process.running = false
    }
  }

  Timer {
    id: verifyTimer
    interval: 500
    onTriggered: {
      root.run("verify", ["timeout", "5", "adb", "-s", root.serial, "shell", "dumpsys", "window"])
    }
  }

  Process {
    id: process
    stdout: StdioCollector { id: output; waitForEnd: true }
    onExited: function(exitCode, exitStatus) {
      watchdog.stop()
      if (!root.busy) return
      if (exitCode !== 0 || exitStatus !== 0) {
        console.warn("Phone lock process failed during " + root.phase + " (exit " + exitCode + ")")
        root.finish(root.phase === "verify" ? "phone.lockUnverified"
          : root.phase === "devices" ? "phone.lockAdbUnavailable" : "phone.lockFailed")
        return
      }
      if (root.phase === "capability") {
        var result = String(output.text || "").trim()
        if (result === "b true") {
          Qt.callLater(root.run, "kdeLock", ["timeout", "4", "busctl", "--user", "call", "org.kde.kdeconnect",
            "/modules/kdeconnect/devices/" + root.deviceId + "/lockdevice",
            "org.kde.kdeconnect.device.lockdevice", "setLocked", "b", "true"])
        } else if (result === "b false") {
          Qt.callLater(root.run, "addresses", ["timeout", "4", "busctl", "--user", "--json=short", "get-property",
            "org.kde.kdeconnect", "/modules/kdeconnect/devices/" + root.deviceId,
            "org.kde.kdeconnect.device", "reachableAddresses"])
        } else root.finish("phone.lockFailed")
      } else if (root.phase === "kdeLock") {
        root.finish("phone.lockRequested")
      } else if (root.phase === "addresses") {
        root.addresses = Model.phoneAddresses(output.text)
        if (!root.addresses || root.addresses.length === 0) {
          root.finish("phone.lockAdbUnavailable")
          return
        }
        Qt.callLater(root.run, "devices", ["timeout", "5", "adb", "devices", "-l"])
      } else if (root.phase === "devices") {
        root.devices = Model.parseAdbDevices(output.text)
        if (!root.devices || root.devices.length === 0 || root.devices.length >= 16) {
          root.finish("phone.lockAdbUnavailable")
          return
        }
        root.index = 0
        root.matches = []
        Qt.callLater(root.checkNextDevice)
      } else if (root.phase === "deviceAddress") {
        if (Model.adbHasPhoneAddress(output.text, root.addresses))
          root.matches = root.matches.concat([root.devices[root.index].serial])
        root.index++
        Qt.callLater(root.checkNextDevice)
      } else if (root.phase === "sleep") {
        verifyTimer.restart()
      } else if (root.phase === "verify") {
        root.finish(Model.adbKeyguardShowing(output.text) ? "phone.lockVerified" : "phone.lockUnverified")
      }
    }
  }
}
