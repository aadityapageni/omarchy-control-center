import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui

Ui.Panel {
  id: root
  moduleName: "io.github.aadityapageni.control-center"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  property string page: "home"
  property bool drawerEntered: false
  property bool focusPrimed: false
  property bool nightlightEnabled: false
  property bool nightlightKnown: false
  property bool nightlightCheckComplete: false
  property bool doNotDisturb: false
  property bool doNotDisturbKnown: false
  property bool doNotDisturbCheckComplete: false
  property string errorKey: ""
  property string vpnMessage: ""
  property string phoneActionMessage: ""
  property var vpnProfiles: []
  property bool vpnKnown: false
  property var pairedPhones: []
  property var phoneDevices: []
  property bool phoneChecked: false
  property bool phoneToolAvailable: true
  property bool notificationHistoryAvailable: true
  property var notificationRows: []
  property bool audioOutputMenuOpen: false

  readonly property var bluetoothAdapter: Bluetooth.defaultAdapter
  readonly property var audioSink: Pipewire.defaultAudioSink
  readonly property var systemBattery: UPower.displayDevice
  readonly property var monitors: Hyprland.monitors ? Hyprland.monitors.values : []
  readonly property var wifiDevice: {
    var devices = Networking.devices ? Networking.devices.values : []
    for (var i = 0; i < devices.length; i++) {
      if (devices[i] && devices[i].type === DeviceType.Wifi) return devices[i]
    }
    return null
  }
  readonly property bool wifiAvailable: Networking.backend === NetworkBackendType.NetworkManager && !!wifiDevice
  readonly property bool audioAvailable: !!(audioSink && audioSink.audio)
  readonly property real audioVolume: audioAvailable ? audioSink.audio.volume : 0
  readonly property bool audioMuted: audioAvailable ? audioSink.audio.muted : true
  readonly property color cardFill: Style.normalFillFor(
    Commons.Color.foreground, Commons.Color.accent, Commons.Color.urgent)
  readonly property color cardBorder: Style.normalBorderFor(
    Commons.Color.foreground, Commons.Color.accent, Commons.Color.urgent)
  readonly property int cardBorderWidth: Style.normalBorderWidth
  readonly property bool systemBatteryAvailable: !!(systemBattery && systemBattery.isPresent
    && isFinite(Number(systemBattery.percentage))
    && Number(systemBattery.percentage) >= 0 && Number(systemBattery.percentage) <= 1)
  readonly property int systemBatteryPercent: systemBatteryAvailable
    ? Math.round(Number(systemBattery.percentage) * 100) : -1
  readonly property bool systemBatteryCharging: !!(systemBattery
    && (systemBattery.state === UPowerDeviceState.Charging
      || systemBattery.state === UPowerDeviceState.PendingCharge))
  readonly property var audioSinkOptions: {
    var result = []
    var nodes = Pipewire.nodes ? Pipewire.nodes.values : []
    for (var i = 0; i < nodes.length; i++) {
      var node = nodes[i]
      if (!node || !node.isSink || node.isStream) continue
      var label = String(node.description || node.name || "")
      result.push({ label: label, node: node })
    }
    return result
  }
  readonly property int audioSinkIndex: {
    for (var i = 0; i < audioSinkOptions.length; i++) {
      var option = audioSinkOptions[i]
      if (option.node === audioSink
          || (option.node && audioSink && option.node.id === audioSink.id)) return i
    }
    return -1
  }
  readonly property var availablePhone: {
    for (var i = 0; i < phoneDevices.length; i++) {
      if (phoneDevices[i].available) return phoneDevices[i]
    }
    return null
  }
  readonly property var displayPageTitle: {
    if (page === "vpn") return strings.t("page.vpn")
    if (page === "phone") return strings.t("page.phone")
    if (page === "notifications") return strings.t("page.notifications")
    return strings.t("panel.title")
  }

  function open() {
    if (!opened) page = "home"
    controller.show()
  }

  function close() {
    controller.hide()
  }

  function toggle() {
    if (opened) close()
    else open()
  }

  function switchPanel(direction) {
    if (bar && typeof bar.switchPanelFrom === "function")
      return bar.switchPanelFrom(hostWidget || root, direction)
    return false
  }

  function toggleWifi() {
    if (wifiAvailable) Networking.wifiEnabled = !Networking.wifiEnabled
  }

  function toggleBluetooth() {
    if (!bluetoothAdapter || bluetoothProcess.running) return
    errorKey = ""
    bluetoothProcess.command = [
      "omarchy-bluetooth-power",
      bluetoothAdapter.enabled ? "off" : "on"
    ]
    bluetoothProcess.running = true
  }

  function toggleNightlight() {
    if (nightlightProcess.running || nightlightStatusProcess.running) return
    errorKey = ""
    nightlightProcess.running = true
  }

  function refreshNightlight() {
    if (!nightlightStatusProcess.running) {
      nightlightCheckComplete = false
      nightlightStatusProcess.running = true
    }
  }

  function toggleDoNotDisturb() {
    if (dndProcess.running) return
    errorKey = ""
    dndProcess.running = true
  }

  function setAudioVolume(value) {
    if (!audioAvailable) return
    audioSink.audio.volume = Math.max(0, Math.min(1, value))
  }

  function setDefaultSink(node) {
    if (!node || audioDeviceProcess.running) return
    if (node.id === undefined || !node.name) {
      errorKey = "error.audioOutput"
      return
    }
    errorKey = ""
    Pipewire.preferredDefaultAudioSink = node
    audioDeviceProcess.command = [
      "omarchy-audio-output-set-default",
      String(node.id),
      String(node.name)
    ]
    audioDeviceProcess.running = true
  }

  function loadDoNotDisturb(raw) {
    var value = String(raw || "").trim()
    if (value === "") {
      doNotDisturb = false
      doNotDisturbKnown = true
      doNotDisturbCheckComplete = true
      if (errorKey === "error.notificationStatus") errorKey = ""
      return
    }
    try {
      var state = JSON.parse(value)
      if (!state || typeof state.dnd !== "boolean") throw new Error("Missing dnd state")
      doNotDisturb = state.dnd
      doNotDisturbKnown = true
      doNotDisturbCheckComplete = true
      if (errorKey === "error.notificationStatus") errorKey = ""
    } catch (error) {
      doNotDisturbKnown = false
      doNotDisturbCheckComplete = true
      errorKey = "error.notificationStatus"
    }
  }

  function loadNotificationHistory(raw) {
    var text = String(raw || "")
    if (text.length > 900000) {
      notificationRows = []
      notificationHistoryAvailable = false
      errorKey = "error.notificationHistory"
      return
    }
    if (text.trim() === "") {
      notificationRows = []
      notificationHistoryAvailable = true
      if (errorKey === "error.notificationHistory") errorKey = ""
      return
    }
    try {
      var history = JSON.parse(text)
      if (!Array.isArray(history)) throw new Error("History must be an array")
      var rows = []
      for (var i = 0; i < history.length && rows.length < 100; i++) {
        var entry = history[i]
        if (!entry || typeof entry !== "object" || Array.isArray(entry)
            || typeof entry.key !== "string" || !/^[A-Za-z0-9_-]{1,120}$/.test(entry.key)
            || typeof entry.closed_ts !== "number" || !isFinite(entry.closed_ts)) continue
        rows.push({
          app: String(entry.app || "").slice(0, 100),
          summary: String(entry.summary || "").slice(0, 180),
          body: String(entry.body || "").slice(0, 320),
          closed_ts: entry.closed_ts
        })
      }
      notificationRows = rows
      notificationHistoryAvailable = true
      if (errorKey === "error.notificationHistory") errorKey = ""
    } catch (error) {
      notificationRows = []
      notificationHistoryAvailable = false
      errorKey = "error.notificationHistory"
    }
  }

  function parseKdeConnectDevices(raw) {
    var text = String(raw || "")
    if (text.length > 32768) return null
    var rows = []
    var lines = text.split("\n")
    for (var i = 0; i < lines.length; i++) {
      var separator = lines[i].indexOf(": ")
      if (separator <= 0) continue
      var id = lines[i].slice(0, separator).trim()
      var name = lines[i].slice(separator + 2).trim()
      if (!/^[A-Za-z0-9_-]{1,128}$/.test(id) || name === "") continue
      rows.push({ id: id, name: name.slice(0, 100) })
      if (rows.length >= 32) break
    }
    return rows
  }

  function refreshPhones() {
    if (phoneListProcess.running || phoneAvailableProcess.running) return
    phoneChecked = false
    phoneToolAvailable = true
    phoneListProcess.running = true
  }

  function phoneStatusKey() {
    if (!phoneChecked) return "state.checking"
    if (!phoneToolAvailable) return "phone.unavailable"
    if (availablePhone) return "phone.connected"
    return pairedPhones.length > 0 ? "phone.offline" : "phone.notPaired"
  }

  function phoneBatteryLabel(battery) {
    if (!battery || !battery.available) return strings.t("battery.unavailable")
    var charge = Commons.I18n.formatNumber(battery.charge) + "%"
    return battery.charging ? charge + " · " + strings.t("battery.charging") : charge
  }

  function mergePhoneLists() {
    var availableIds = []
    for (var i = 0; i < phoneDevices.length; i++) availableIds.push(phoneDevices[i].id)
    var combined = []
    for (var j = 0; j < pairedPhones.length; j++) {
      var device = pairedPhones[j]
      combined.push({
        id: device.id,
        name: device.name,
        available: availableIds.indexOf(device.id) !== -1
      })
    }
    phoneDevices = combined
    phoneChecked = true
    phoneToolAvailable = true
  }

  function runPhoneAction(deviceId, action) {
    if (phoneActionProcess.running || !/^[A-Za-z0-9_-]{1,128}$/.test(deviceId)) return
    var flag = ""
    if (action === "ping") flag = "--ping"
    else if (action === "ring") flag = "--ring"
    else if (action === "lock") flag = "--lock"
    if (flag === "") return
    phoneActionMessage = ""
    phoneActionProcess.command = ["kdeconnect-cli", "--device", deviceId, flag]
    phoneActionProcess.running = true
  }

  function splitNmcliFields(line) {
    var fields = []
    var field = ""
    var escaped = false
    for (var i = 0; i < line.length; i++) {
      var character = line.charAt(i)
      if (escaped) {
        field += character === "n" ? "\n" : character
        escaped = false
      } else if (character === "\\") {
        escaped = true
      } else if (character === ":") {
        fields.push(field)
        field = ""
      } else {
        field += character
      }
    }
    if (escaped) field += "\\"
    fields.push(field)
    return fields
  }

  function parseVpnProfiles(raw) {
    var text = String(raw || "")
    if (text.length > 262144) return null
    var profiles = []
    var lines = text.split("\n")
    for (var i = 0; i < lines.length && profiles.length < 64; i++) {
      if (lines[i] === "") continue
      var fields = splitNmcliFields(lines[i])
      if (fields.length < 3 || fields[0] === "") continue
      var type = fields[1].toLowerCase()
      if (type !== "vpn" && type !== "wireguard") continue
      profiles.push({
        name: fields[0].slice(0, 160),
        type: type,
        connected: fields[2] !== "" && fields[2] !== "--"
      })
    }
    return profiles
  }

  function refreshVpn() {
    if (vpnListProcess.running || vpnActionProcess.running) return
    vpnKnown = false
    vpnMessage = ""
    vpnListProcess.running = true
  }

  function toggleVpn(profile) {
    if (!profile || vpnActionProcess.running) return
    vpnMessage = ""
    var action = profile.connected ? "down" : "up"
    vpnActionProcess.command = [
      "nmcli",
      "--wait",
      "15",
      "connection",
      action,
      "id",
      profile.name
    ]
    vpnActionProcess.running = true
  }

  readonly property bool vpnConnected: {
    for (var i = 0; i < vpnProfiles.length; i++) {
      if (vpnProfiles[i].connected) return true
    }
    return false
  }

  function vpnStatusText() {
    if (!vpnKnown) return strings.t("state.checking")
    if (vpnMessage !== "" && vpnProfiles.length === 0) return strings.t("state.unavailable")
    if (!vpnProfiles.length) return strings.t("vpn.none")
    return strings.t(vpnConnected ? "state.connected" : "state.disconnected")
  }

  onOpenedChanged: {
    if (opened) {
      page = "home"
      drawerEntered = false
      audioOutputMenuOpen = false
      focusPrimed = false
      focusPrimeTimer.stop()
      closeTimer.stop()
      if (bar) bar.requestPopout(hostWidget || root)
      Qt.callLater(function() {
        if (!root.opened) return
        if (surface.contentReady) root.drawerEntered = true
        keyCatcher.forceActiveFocus()
        if (surface.backingWindowVisible) focusPrimeTimer.restart()
        root.refreshNightlight()
        root.refreshVpn()
        root.refreshPhones()
        for (var i = 0; i < displayRepeater.count; i++) {
          var row = displayRepeater.itemAt(i)
          if (row) row.refresh()
        }
      })
    } else {
      if (bar && bar.activePopout === (hostWidget || root))
        bar.releasePopout(hostWidget || root)
      drawerEntered = false
      focusPrimed = false
      focusPrimeTimer.stop()
      closeTimer.interval = popoutSwitchClosing ? 0 : 190
      closeTimer.restart()
    }
  }

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  FileView {
    path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state"))
      + "/omarchy/notifications/quiet.json"
    watchChanges: true
    printErrors: false
    onLoaded: root.loadDoNotDisturb(text())
    onLoadFailed: root.loadDoNotDisturb("")
  }

  FileView {
    path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state"))
      + "/omarchy/notifications/history.json"
    watchChanges: true
    printErrors: false
    onLoaded: root.loadNotificationHistory(text())
    onLoadFailed: root.loadNotificationHistory("")
  }

  Process {
    id: nightlightStatusProcess
    command: ["omarchy", "toggle", "nightlight", "--status"]
    stdout: StdioCollector { id: nightlightStatusOutput; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.nightlightKnown = false
        root.nightlightCheckComplete = true
        root.errorKey = "error.nightlightStatus"
        return
      }
      try {
        var state = JSON.parse(String(nightlightStatusOutput.text || ""))
        if (!state || typeof state.enabled !== "boolean") throw new Error("Missing enabled state")
        root.nightlightEnabled = state.enabled
        root.nightlightKnown = true
        root.nightlightCheckComplete = true
        if (root.errorKey === "error.nightlightStatus") root.errorKey = ""
      } catch (error) {
        root.nightlightKnown = false
        root.nightlightCheckComplete = true
        root.errorKey = "error.nightlightStatus"
      }
    }
  }

  Process {
    id: nightlightProcess
    command: ["omarchy", "toggle", "nightlight"]
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.errorKey = "error.nightlight"
        return
      }
      root.refreshNightlight()
    }
  }

  Process {
    id: bluetoothProcess
    onExited: function(exitCode) {
      if (exitCode !== 0) root.errorKey = "error.bluetooth"
    }
  }

  Process {
    id: dndProcess
    command: ["omarchy", "toggle", "notification", "silencing"]
    onExited: function(exitCode) {
      if (exitCode !== 0) root.errorKey = "error.notifications"
    }
  }

  Process {
    id: audioDeviceProcess
    onExited: function(exitCode) {
      if (exitCode !== 0) root.errorKey = "error.audioOutput"
    }
  }

  Process {
    id: phoneListProcess
    command: ["kdeconnect-cli", "--list-devices", "--id-name-only"]
    stdout: StdioCollector { id: pairedPhoneOutput; waitForEnd: true }
    onExited: function(exitCode) {
      var result = root.parseKdeConnectDevices(pairedPhoneOutput.text)
      if (exitCode !== 0 || result === null) {
        root.phoneToolAvailable = false
        root.phoneChecked = true
        root.pairedPhones = []
        root.phoneDevices = []
        return
      }
      root.pairedPhones = result
      phoneAvailableProcess.running = true
    }
  }

  Process {
    id: phoneAvailableProcess
    command: ["kdeconnect-cli", "--list-available", "--id-name-only"]
    stdout: StdioCollector { id: availablePhoneOutput; waitForEnd: true }
    onExited: function(exitCode) {
      var result = root.parseKdeConnectDevices(availablePhoneOutput.text)
      if (exitCode !== 0 || result === null) {
        root.phoneToolAvailable = false
        root.phoneChecked = true
        root.phoneDevices = []
        return
      }
      root.phoneDevices = result
      root.mergePhoneLists()
    }
  }

  Process {
    id: phoneActionProcess
    onExited: function(exitCode) {
      root.phoneActionMessage = strings.t(exitCode === 0 ? "phone.actionSent" : "phone.actionFailed")
    }
  }

  Process {
    id: vpnListProcess
    command: ["nmcli", "-t", "--escape", "yes", "-f", "NAME,TYPE,DEVICE", "connection", "show"]
    stdout: StdioCollector { id: vpnListOutput; waitForEnd: true }
    stderr: StdioCollector { id: vpnListError; waitForEnd: true }
    onExited: function(exitCode) {
      var result = root.parseVpnProfiles(vpnListOutput.text)
      root.vpnKnown = true
      if (exitCode !== 0 || result === null) {
        root.vpnProfiles = []
        root.vpnMessage = String(vpnListError.text || "").trim().slice(0, 220)
        if (root.vpnMessage === "") root.vpnMessage = strings.t("error.vpnStatus")
        return
      }
      root.vpnProfiles = result
    }
  }

  Process {
    id: vpnActionProcess
    stdout: StdioCollector { id: vpnActionOutput; waitForEnd: true }
    stderr: StdioCollector { id: vpnActionError; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.vpnMessage = String(vpnActionError.text || vpnActionOutput.text || "")
          .trim().slice(0, 220)
        if (root.vpnMessage === "") root.vpnMessage = strings.t("error.vpnAction")
        return
      }
      root.vpnMessage = strings.t("vpn.actionSucceeded")
      Qt.callLater(function() { root.refreshVpn() })
    }
  }

  Timer {
    id: closeTimer
    interval: 190
    repeat: false
  }

  Timer {
    id: focusPrimeTimer
    interval: 75
    repeat: false
    onTriggered: if (root.opened) root.focusPrimed = true
  }

  Ui.OverlayWindow {
    id: surface
    shown: root.opened || closeTimer.running
    shownKeyboardFocus: root.opened
      ? (root.focusPrimed ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive)
      : WlrKeyboardFocus.None
    mask: Region { item: root.opened ? overlayContent : null }

    Shortcut {
      sequence: "Escape"
      context: Qt.WindowShortcut
      enabled: root.opened
      onActivated: root.close()
    }

    Shortcut {
      sequence: "Tab"
      context: Qt.WindowShortcut
      enabled: root.opened
      onActivated: root.switchPanel(1)
    }

    Shortcut {
      sequence: "Shift+Tab"
      context: Qt.WindowShortcut
      enabled: root.opened
      onActivated: root.switchPanel(-1)
    }

    onShownChanged: {
      if (!shown) return
      Qt.callLater(function() {
        var anchorWindow = root.anchorItem ? root.anchorItem.QsWindow.window : null
        if (anchorWindow && anchorWindow.screen) surface.targetScreen = anchorWindow.screen
      })
    }

    Connections {
      target: surface
      function onContentReadyChanged() {
        if (!surface.contentReady || !root.opened) return
        Qt.callLater(function() {
          if (root.opened && surface.contentReady) {
            root.drawerEntered = true
            focusPrimeTimer.restart()
          }
        })
      }

      function onBackingWindowVisibleChanged() {
        if (root.opened && surface.backingWindowVisible) focusPrimeTimer.restart()
      }
    }

    Ui.PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      blocked: true

      Item {
        id: overlayContent
        anchors.fill: parent

        MouseArea {
          id: dismissArea
          anchors.fill: parent
          enabled: root.opened
          acceptedButtons: Qt.AllButtons

          function inBarRegion(px, py) {
            if (!root.bar) return false
            var strip = root.bar.barSize
            if (root.bar.position === "bottom") return py >= surface.height - strip
            if (root.bar.position === "left") return px <= strip
            if (root.bar.position === "right") return px >= surface.width - strip
            return py <= strip
          }

          function barPoint(px, py) {
            if (!root.bar) return Qt.point(px, py)
            if (root.bar.position === "bottom")
              return Qt.point(px, py - (surface.height - root.bar.barSize))
            if (root.bar.position === "right")
              return Qt.point(px - (surface.width - root.bar.barSize), py)
            return Qt.point(px, py)
          }

          function clickBarTarget(px, py, button) {
            var anchorWindow = root.anchorItem ? root.anchorItem.QsWindow.window : null
            if (!anchorWindow || !anchorWindow.contentItem || !root.bar || !root.bar.clickTargets)
              return false
            var point = barPoint(px, py)
            var targets = root.bar.clickTargets
            for (var i = targets.length - 1; i >= 0; i--) {
              var target = targets[i]
              if (!target || !target.triggerPress || target.visible === false
                  || target.opacity === 0 || !target.mapToItem) continue
              if (root.bar.targetBelongsToWindow
                  && !root.bar.targetBelongsToWindow(target, anchorWindow)) continue
              var bounds = target.mapToItem(anchorWindow.contentItem, 0, 0)
              if (point.x >= bounds.x && point.x <= bounds.x + target.width
                  && point.y >= bounds.y && point.y <= bounds.y + target.height) {
                target.triggerPress(button)
                return true
              }
            }
            return false
          }

          onClicked: function(mouse) {
            if (inBarRegion(mouse.x, mouse.y)
                && clickBarTarget(mouse.x, mouse.y, mouse.button)) return
            root.close()
          }
        }

        Rectangle {
          id: drawer
          property real edgeMargin: Style.space(16)
          readonly property real targetWidth: root.page === "notifications"
            ? Math.max(1, surface.width - edgeMargin * 2)
            : Math.min(Style.space(440), Math.max(1, surface.width - edgeMargin * 2))
          readonly property real targetHeight: root.page === "notifications"
            ? Math.max(1, surface.height - edgeMargin * 2)
            : Math.min(Style.space(760), Math.max(1, surface.height - edgeMargin * 2))

          x: root.drawerEntered ? surface.width - width - edgeMargin : surface.width
          y: Math.max(edgeMargin, (surface.height - height) / 2)
          width: targetWidth
          height: targetHeight
          radius: Style.cornerRadius
          color: Commons.Color.popups.background
          border.width: Style.normalBorderWidth
          border.color: Commons.Color.popups.border
          clip: true

          Behavior on x {
            NumberAnimation {
              duration: Style.duration(190)
              easing.type: Easing.OutCubic
            }
          }

          MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
          }

          ColumnLayout {
            anchors.fill: parent
            anchors.margins: Style.space(18)
            spacing: Style.space(12)

            RowLayout {
              Layout.fillWidth: true
              spacing: Style.space(8)

              Ui.Button {
                visible: root.page !== "home"
                text: strings.t("panel.back")
                bordered: true
                onClicked: root.page = "home"
              }

              ColumnLayout {
                Layout.fillWidth: true
                spacing: Style.space(2)

                Text {
                  Layout.fillWidth: true
                  textFormat: Text.PlainText
                  text: root.displayPageTitle
                  color: Commons.Color.foreground
                  font.family: root.bar && root.bar.fontFamily !== ""
                    ? root.bar.fontFamily : Style.font.family
                  font.pixelSize: Style.font.subtitle
                  font.bold: true
                  elide: Text.ElideRight
                }

                Text {
                  Layout.fillWidth: true
                  visible: root.page === "home"
                  textFormat: Text.PlainText
                  text: strings.t("panel.subtitle")
                  color: Commons.Color.muted
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                  elide: Text.ElideRight
                }
              }

              Ui.Button {
                text: strings.t("panel.close")
                bordered: true
                onClicked: root.close()
              }
            }

            StackLayout {
              Layout.fillWidth: true
              Layout.fillHeight: true
              currentIndex: root.page === "vpn" ? 1
                : root.page === "phone" ? 2
                : root.page === "notifications" ? 3 : 0

              ScrollView {
                id: homeScroll
                clip: true
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                  width: homeScroll.availableWidth
                  spacing: Style.space(10)

                  Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: quickContent.implicitHeight + Style.space(24)
                    radius: Style.cornerRadius
                    color: root.cardFill
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorder

                    ColumnLayout {
                      id: quickContent
                      anchors.fill: parent
                      anchors.margins: Style.space(12)
                      spacing: Style.space(8)

                      Text {
                        Layout.fillWidth: true
                        textFormat: Text.PlainText
                        text: strings.t("panel.quickSettings")
                        color: Commons.Color.foreground
                        font.family: Style.font.family
                        font.pixelSize: Style.font.body
                        font.bold: true
                      }

                      GridLayout {
                        Layout.fillWidth: true
                        columns: 3
                        rowSpacing: Style.space(7)
                        columnSpacing: Style.space(7)

                        QuickTile {
                          Layout.fillWidth: true
                          Layout.minimumWidth: 0
                          title: strings.t("control.wifi")
                          symbol: "⌁"
                          active: root.wifiAvailable && Networking.wifiEnabled
                          status: !root.wifiAvailable
                            ? strings.t("state.unavailable")
                            : (Networking.wifiEnabled ? strings.t("state.on") : strings.t("state.off"))
                          enabled: root.wifiAvailable
                          onClicked: root.toggleWifi()
                        }

                        QuickTile {
                          Layout.fillWidth: true
                          Layout.minimumWidth: 0
                          title: strings.t("control.bluetooth")
                          symbol: "ᛒ"
                          active: !!root.bluetoothAdapter && root.bluetoothAdapter.enabled
                          status: !root.bluetoothAdapter
                            ? strings.t("state.unavailable")
                            : (root.bluetoothAdapter.enabled ? strings.t("state.on") : strings.t("state.off"))
                          enabled: !!root.bluetoothAdapter && !bluetoothProcess.running
                          onClicked: root.toggleBluetooth()
                        }

                        QuickTile {
                          Layout.fillWidth: true
                          Layout.minimumWidth: 0
                          title: strings.t("control.vpn")
                          symbol: "⌑"
                          active: root.vpnConnected
                          status: root.vpnStatusText()
                          onClicked: {
                            root.page = "vpn"
                            root.refreshVpn()
                          }
                        }

                        QuickTile {
                          Layout.fillWidth: true
                          Layout.minimumWidth: 0
                          title: strings.t("control.nightlight")
                          symbol: "☼"
                          active: root.nightlightKnown && root.nightlightEnabled
                          status: !root.nightlightKnown
                            ? strings.t(root.nightlightCheckComplete ? "state.unavailable" : "state.checking")
                            : (root.nightlightEnabled ? strings.t("state.on") : strings.t("state.off"))
                          enabled: !nightlightProcess.running && !nightlightStatusProcess.running
                          onClicked: root.toggleNightlight()
                        }

                        QuickTile {
                          Layout.fillWidth: true
                          Layout.minimumWidth: 0
                          title: strings.t("control.notifications")
                          symbol: "◌"
                          active: root.doNotDisturbKnown && root.doNotDisturb
                          status: !root.doNotDisturbKnown
                            ? strings.t(root.doNotDisturbCheckComplete ? "state.unavailable" : "state.checking")
                            : (root.doNotDisturb ? strings.t("state.on") : strings.t("state.off"))
                          enabled: !dndProcess.running
                          onClicked: root.toggleDoNotDisturb()
                        }
                      }
                    }
                  }

                  Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: displayContent.implicitHeight + Style.space(24)
                    radius: Style.cornerRadius
                    color: root.cardFill
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorder

                    ColumnLayout {
                      id: displayContent
                      anchors.fill: parent
                      anchors.margins: Style.space(12)
                      spacing: Style.space(10)

                      Text {
                        Layout.fillWidth: true
                        textFormat: Text.PlainText
                        text: strings.t("panel.displays")
                        color: Commons.Color.foreground
                        font.family: Style.font.family
                        font.pixelSize: Style.font.body
                        font.bold: true
                      }

                      Repeater {
                        id: displayRepeater
                        model: root.monitors
                        MonitorBrightnessRow {
                          required property var modelData
                          Layout.fillWidth: true
                          monitorName: String(modelData.name || "")
                          focused: !!modelData.focused
                          Component.onCompleted: if (root.opened) refresh()
                        }
                      }

                      Text {
                        Layout.fillWidth: true
                        visible: root.monitors.length === 0
                        textFormat: Text.PlainText
                        text: strings.t("display.none")
                        color: Commons.Color.muted
                        font.family: Style.font.family
                        font.pixelSize: Style.font.bodySmall
                      }
                    }
                  }

                  Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: audioContent.implicitHeight + Style.space(24)
                    radius: Style.cornerRadius
                    color: root.cardFill
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorder

                    ColumnLayout {
                      id: audioContent
                      anchors.fill: parent
                      anchors.margins: Style.space(12)
                      spacing: Style.space(8)

                      RowLayout {
                        Layout.fillWidth: true

                        Text {
                          Layout.fillWidth: true
                          textFormat: Text.PlainText
                          text: strings.t("panel.audio")
                          color: Commons.Color.foreground
                          font.family: Style.font.family
                          font.pixelSize: Style.font.body
                          font.bold: true
                        }

                        Text {
                          textFormat: Text.PlainText
                          text: root.audioAvailable
                            ? Commons.I18n.formatNumber(Math.round(Math.min(1, root.audioVolume) * 100)) + "%"
                            : strings.t("state.unavailable")
                          color: Commons.Color.muted
                          font.family: Style.font.family
                          font.pixelSize: Style.font.bodySmall
                        }

                        Ui.Button {
                          text: root.audioMuted ? strings.t("audio.unmute") : strings.t("audio.mute")
                          bordered: true
                          enabled: root.audioAvailable
                          onClicked: if (root.audioAvailable)
                            root.audioSink.audio.muted = !root.audioMuted
                        }
                      }

                      Slider {
                        id: volumeSlider
                        Layout.fillWidth: true
                        from: 0
                        to: 100
                        value: root.audioAvailable ? root.audioVolume * 100 : 0
                        enabled: root.audioAvailable
                        onMoved: root.setAudioVolume(value / 100)

                        background: Rectangle {
                          x: volumeSlider.leftPadding
                          y: volumeSlider.topPadding + (volumeSlider.availableHeight - height) / 2
                          width: volumeSlider.availableWidth
                          height: Style.space(4)
                          radius: Math.min(Style.cornerRadius, height / 2)
                          color: root.cardBorder

                          Rectangle {
                            width: volumeSlider.visualPosition * parent.width
                            height: parent.height
                            radius: parent.radius
                            color: Commons.Color.accent
                          }
                        }

                        handle: Rectangle {
                          x: volumeSlider.leftPadding
                            + volumeSlider.visualPosition * (volumeSlider.availableWidth - width)
                          y: volumeSlider.topPadding + (volumeSlider.availableHeight - height) / 2
                          width: Style.space(14)
                          height: width
                          radius: width / 2
                          color: volumeSlider.enabled ? Commons.Color.accent : Commons.Color.muted
                        }
                      }

                      Ui.Button {
                        Layout.fillWidth: true
                        text: root.audioSinkIndex >= 0
                          ? root.audioSinkOptions[root.audioSinkIndex].label
                          : strings.t("audio.noOutputs")
                        fontSize: Style.font.bodySmall
                        leftAlign: true
                        bordered: true
                        enabled: root.audioSinkOptions.length > 0 && !audioDeviceProcess.running
                        onClicked: root.audioOutputMenuOpen = !root.audioOutputMenuOpen
                      }

                      ColumnLayout {
                        Layout.fillWidth: true
                        visible: root.audioOutputMenuOpen
                        spacing: Style.space(3)

                        Repeater {
                          model: root.audioSinkOptions
                          Ui.Button {
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            text: modelData.label
                            fontSize: Style.font.bodySmall
                            leftAlign: true
                            bordered: true
                            active: index === root.audioSinkIndex
                            enabled: !audioDeviceProcess.running
                            onClicked: {
                              root.setDefaultSink(modelData.node)
                              root.audioOutputMenuOpen = false
                            }
                          }
                        }
                      }
                    }
                  }

                  Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: phoneContent.implicitHeight + Style.space(24)
                    radius: Style.cornerRadius
                    color: root.cardFill
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorder

                    ColumnLayout {
                      id: phoneContent
                      anchors.fill: parent
                      anchors.margins: Style.space(12)
                      spacing: Style.space(7)

                      RowLayout {
                        Layout.fillWidth: true
                        spacing: Style.space(8)

                        ColumnLayout {
                          Layout.fillWidth: true
                          spacing: Style.space(3)

                          Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: strings.t("panel.phone")
                            color: Commons.Color.foreground
                            font.family: Style.font.family
                            font.pixelSize: Style.font.body
                            font.bold: true
                          }

                          Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: root.availablePhone
                              ? root.availablePhone.name
                              : strings.t(root.phoneStatusKey())
                            color: Commons.Color.muted
                            font.family: Style.font.family
                            font.pixelSize: Style.font.bodySmall
                            elide: Text.ElideRight
                          }
                        }

                        Ui.Button {
                          text: strings.t("panel.more")
                          bordered: true
                          onClicked: root.page = "phone"
                        }
                      }

                      RowLayout {
                        visible: !!root.availablePhone
                        Layout.fillWidth: true
                        spacing: Style.space(6)

                        Text {
                          textFormat: Text.PlainText
                          text: strings.t("battery.phone")
                          color: Commons.Color.muted
                          font.family: Style.font.family
                          font.pixelSize: Style.font.bodySmall
                        }

                        Item { Layout.fillWidth: true }

                        Loader {
                          id: availablePhoneBatteryLoader
                          active: !!root.availablePhone
                          source: active ? Qt.resolvedUrl("PhoneBattery.qml") : ""
                          visible: false
                        }

                        Binding {
                          target: availablePhoneBatteryLoader.item
                          property: "deviceId"
                          value: root.availablePhone ? root.availablePhone.id : ""
                          when: !!availablePhoneBatteryLoader.item
                        }

                        Text {
                          textFormat: Text.PlainText
                          text: root.phoneBatteryLabel(availablePhoneBatteryLoader.item)
                          color: availablePhoneBatteryLoader.item
                            && availablePhoneBatteryLoader.item.available
                            ? Commons.Color.foreground : Commons.Color.muted
                          font.family: Style.font.family
                          font.pixelSize: Style.font.bodySmall
                        }
                      }
                    }
                  }

                  Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: notificationsContent.implicitHeight + Style.space(24)
                    radius: Style.cornerRadius
                    color: root.cardFill
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorder

                    ColumnLayout {
                      id: notificationsContent
                      anchors.fill: parent
                      anchors.margins: Style.space(12)
                      spacing: Style.space(8)

                      RowLayout {
                        Layout.fillWidth: true

                        Text {
                          Layout.fillWidth: true
                          textFormat: Text.PlainText
                          text: strings.t("panel.recentNotifications")
                          color: Commons.Color.foreground
                          font.family: Style.font.family
                          font.pixelSize: Style.font.body
                          font.bold: true
                        }

                        Ui.Button {
                          text: strings.t("panel.viewAll")
                          bordered: true
                          onClicked: root.page = "notifications"
                        }
                      }

                      Repeater {
                        model: root.notificationRows.slice(0, 3)
                        delegate: Rectangle {
                          required property var modelData
                          Layout.fillWidth: true
                          implicitHeight: notificationContent.implicitHeight + Style.space(14)
                          radius: Math.min(Style.cornerRadius, Style.space(8))
                          color: root.cardFill
                          border.width: root.cardBorderWidth
                          border.color: root.cardBorder

                          ColumnLayout {
                            id: notificationContent
                            anchors.fill: parent
                            anchors.margins: Style.space(7)
                            spacing: Style.space(3)

                            Text {
                              Layout.fillWidth: true
                              textFormat: Text.PlainText
                              text: modelData.app
                              visible: modelData.app !== ""
                              color: Commons.Color.muted
                              font.family: Style.font.family
                              font.pixelSize: Style.font.bodySmall
                              elide: Text.ElideRight
                            }

                            Text {
                              Layout.fillWidth: true
                              textFormat: Text.PlainText
                              text: modelData.summary
                              color: Commons.Color.foreground
                              font.family: Style.font.family
                              font.pixelSize: Style.font.body
                              font.bold: true
                              wrapMode: Text.WordWrap
                            }

                            Text {
                              Layout.fillWidth: true
                              visible: modelData.body !== ""
                              textFormat: Text.PlainText
                              text: modelData.body
                              color: Commons.Color.muted
                              font.family: Style.font.family
                              font.pixelSize: Style.font.bodySmall
                              wrapMode: Text.WordWrap
                            }
                          }
                        }
                      }

                      Text {
                        Layout.fillWidth: true
                        visible: root.notificationRows.length === 0
                        textFormat: Text.PlainText
                        text: strings.t(root.notificationHistoryAvailable
                          ? "notifications.empty" : "error.notificationHistory")
                        color: root.notificationHistoryAvailable
                          ? Commons.Color.muted : Commons.Color.urgent
                        font.family: Style.font.family
                        font.pixelSize: Style.font.bodySmall
                        wrapMode: Text.WordWrap
                      }

                      Text {
                        Layout.fillWidth: true
                        visible: root.errorKey !== ""
                        textFormat: Text.PlainText
                        text: root.errorKey === "" ? "" : strings.t(root.errorKey)
                        color: Commons.Color.urgent
                        font.family: Style.font.family
                        font.pixelSize: Style.font.bodySmall
                        wrapMode: Text.WordWrap
                      }
                    }
                  }
                }
              }

              ScrollView {
                id: vpnScroll
                clip: true
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                  width: vpnScroll.availableWidth
                  spacing: Style.space(10)

                  Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: strings.t("vpn.description")
                    color: Commons.Color.muted
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }

                  Repeater {
                    model: root.vpnProfiles
                    QuickTile {
                      required property var modelData
                      Layout.fillWidth: true
                      title: modelData.name
                      symbol: modelData.type === "wireguard" ? "⌁" : "⌑"
                      active: !!modelData.connected
                      status: strings.t(modelData.connected ? "state.connected" : "state.disconnected")
                      enabled: !vpnActionProcess.running
                      onClicked: root.toggleVpn(modelData)
                    }
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: root.vpnKnown && root.vpnProfiles.length === 0 && root.vpnMessage === ""
                    textFormat: Text.PlainText
                    text: strings.t("vpn.none")
                    color: Commons.Color.muted
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: !root.vpnKnown
                    textFormat: Text.PlainText
                    text: strings.t("state.checking")
                    color: Commons.Color.muted
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: root.vpnMessage !== ""
                    textFormat: Text.PlainText
                    text: root.vpnMessage
                    color: root.vpnMessage === strings.t("vpn.actionSucceeded")
                      ? Commons.Color.accent : Commons.Color.urgent
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }
                }
              }

              ScrollView {
                id: phoneScroll
                clip: true
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                  width: phoneScroll.availableWidth
                  spacing: Style.space(10)

                  Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: strings.t("phone.description")
                    color: Commons.Color.muted
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }

                  Repeater {
                    model: root.phoneDevices
                    Rectangle {
                      required property var modelData
                      Layout.fillWidth: true
                      implicitHeight: phoneRow.implicitHeight + Style.space(24)
                      radius: Style.cornerRadius
                      color: root.cardFill
                      border.width: root.cardBorderWidth
                      border.color: root.cardBorder

                      ColumnLayout {
                        id: phoneRow
                        anchors.fill: parent
                        anchors.margins: Style.space(12)
                        spacing: Style.space(8)

                        RowLayout {
                          Layout.fillWidth: true

                          Text {
                            Layout.fillWidth: true
                            textFormat: Text.PlainText
                            text: modelData.name
                            color: Commons.Color.foreground
                            font.family: Style.font.family
                            font.pixelSize: Style.font.body
                            font.bold: true
                            elide: Text.ElideRight
                          }

                          Text {
                            textFormat: Text.PlainText
                            text: strings.t(modelData.available ? "phone.connected" : "phone.offline")
                            color: modelData.available ? Commons.Color.accent : Commons.Color.muted
                            font.family: Style.font.family
                            font.pixelSize: Style.font.bodySmall
                          }
                        }

                        RowLayout {
                          Layout.fillWidth: true
                          spacing: Style.space(6)

                          Text {
                            textFormat: Text.PlainText
                            text: strings.t("battery.phone")
                            color: Commons.Color.muted
                            font.family: Style.font.family
                            font.pixelSize: Style.font.bodySmall
                          }

                          Item { Layout.fillWidth: true }

                          Loader {
                            id: phoneBatteryLoader
                            active: modelData.available
                            source: active ? Qt.resolvedUrl("PhoneBattery.qml") : ""
                            visible: false
                          }

                          Binding {
                            target: phoneBatteryLoader.item
                            property: "deviceId"
                            value: modelData.id
                            when: !!phoneBatteryLoader.item
                          }

                          Text {
                            textFormat: Text.PlainText
                            text: root.phoneBatteryLabel(phoneBatteryLoader.item)
                            color: phoneBatteryLoader.item && phoneBatteryLoader.item.available
                              ? Commons.Color.foreground : Commons.Color.muted
                            font.family: Style.font.family
                            font.pixelSize: Style.font.bodySmall
                          }
                        }

                        RowLayout {
                          Layout.fillWidth: true

                          Ui.Button {
                            Layout.fillWidth: true
                            text: strings.t("phone.ping")
                            bordered: true
                            enabled: modelData.available && !phoneActionProcess.running
                            onClicked: root.runPhoneAction(modelData.id, "ping")
                          }

                          Ui.Button {
                            Layout.fillWidth: true
                            text: strings.t("phone.ring")
                            bordered: true
                            enabled: modelData.available && !phoneActionProcess.running
                            onClicked: root.runPhoneAction(modelData.id, "ring")
                          }

                          Ui.Button {
                            Layout.fillWidth: true
                            text: strings.t("phone.lock")
                            bordered: true
                            enabled: modelData.available && !phoneActionProcess.running
                            onClicked: root.runPhoneAction(modelData.id, "lock")
                          }
                        }
                      }
                    }
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: !root.phoneChecked
                    textFormat: Text.PlainText
                    text: strings.t("state.checking")
                    color: Commons.Color.muted
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: root.phoneChecked && (!root.phoneToolAvailable || root.phoneDevices.length === 0)
                    textFormat: Text.PlainText
                    text: strings.t(root.phoneToolAvailable
                      ? "phone.notPaired" : "phone.unavailable")
                    color: root.phoneToolAvailable ? Commons.Color.muted : Commons.Color.urgent
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: root.phoneActionMessage !== ""
                    textFormat: Text.PlainText
                    text: root.phoneActionMessage
                    color: root.phoneActionMessage === strings.t("phone.actionSent")
                      ? Commons.Color.accent : Commons.Color.urgent
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }
                }
              }

              ScrollView {
                id: notificationsScroll
                clip: true
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                ColumnLayout {
                  width: notificationsScroll.availableWidth
                  spacing: Style.space(10)

                  Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: strings.t("notifications.subtitle")
                    color: Commons.Color.muted
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }

                  Repeater {
                    model: root.notificationRows
                    delegate: Rectangle {
                      required property var modelData
                      Layout.fillWidth: true
                      implicitHeight: notificationCard.implicitHeight + Style.space(24)
                      radius: Style.cornerRadius
                      color: root.cardFill
                      border.width: root.cardBorderWidth
                      border.color: root.cardBorder

                      ColumnLayout {
                        id: notificationCard
                        anchors.fill: parent
                        anchors.margins: Style.space(12)
                        spacing: Style.space(5)

                        Text {
                          Layout.fillWidth: true
                          visible: modelData.app !== ""
                          textFormat: Text.PlainText
                          text: modelData.app
                          color: Commons.Color.muted
                          font.family: Style.font.family
                          font.pixelSize: Style.font.bodySmall
                          elide: Text.ElideRight
                        }

                        Text {
                          Layout.fillWidth: true
                          textFormat: Text.PlainText
                          text: modelData.summary
                          color: Commons.Color.foreground
                          font.family: Style.font.family
                          font.pixelSize: Style.font.body
                          font.bold: true
                          wrapMode: Text.WordWrap
                        }

                        Text {
                          Layout.fillWidth: true
                          visible: modelData.body !== ""
                          textFormat: Text.PlainText
                          text: modelData.body
                          color: Commons.Color.muted
                          font.family: Style.font.family
                          font.pixelSize: Style.font.bodySmall
                          wrapMode: Text.WordWrap
                        }
                      }
                    }
                  }

                  Text {
                    Layout.fillWidth: true
                    visible: root.notificationRows.length === 0
                    textFormat: Text.PlainText
                    text: strings.t(root.notificationHistoryAvailable
                      ? "notifications.empty" : "error.notificationHistory")
                    color: root.notificationHistoryAvailable
                      ? Commons.Color.muted : Commons.Color.urgent
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.WordWrap
                  }
                }
              }
            }

            Rectangle {
              Layout.fillWidth: true
              implicitHeight: Style.space(42)
              radius: Style.cornerRadius
              color: root.cardFill
              border.width: root.cardBorderWidth
              border.color: root.cardBorder

              RowLayout {
                anchors.fill: parent
                anchors.margins: Style.space(10)
                spacing: Style.space(8)

                Text {
                  textFormat: Text.PlainText
                  text: strings.t("battery.laptop")
                  color: Commons.Color.foreground
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                }

                Item { Layout.fillWidth: true }

                Text {
                  textFormat: Text.PlainText
                  text: root.systemBatteryAvailable
                    ? Commons.I18n.formatNumber(root.systemBatteryPercent) + "%"
                    : strings.t("battery.unavailable")
                  color: root.systemBatteryAvailable
                    ? root.systemBatteryPercent <= 15 ? Commons.Color.urgent : Commons.Color.foreground
                    : Commons.Color.muted
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                  font.bold: true
                }

                Text {
                  visible: root.systemBatteryAvailable && root.systemBatteryCharging
                  textFormat: Text.PlainText
                  text: strings.t("battery.charging")
                  color: Commons.Color.accent
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                }
              }
            }
          }
        }
      }
    }
  }

  Variants {
    model: root.opened && surface.targetScreen ? Quickshell.screens : []

    delegate: Component {
      PanelWindow {
        required property var modelData
        screen: modelData
        visible: root.opened && !!surface.targetScreen
          && modelData.name !== surface.targetScreen.name
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore

        WlrLayershell.namespace: "omarchy-control-center-dismiss"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        anchors { top: true; bottom: true; left: true; right: true }

        MouseArea {
          anchors.fill: parent
          acceptedButtons: Qt.AllButtons
          onPressed: root.close()
        }
      }
    }
  }
}
