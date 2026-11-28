import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Panel {
  id: root
  moduleName: "io.github.aadityapageni.control-center"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  property bool nightlightEnabled: false
  property bool nightlightKnown: false
  property bool nightlightCheckComplete: false
  property bool doNotDisturb: false
  property bool doNotDisturbKnown: false
  property bool doNotDisturbCheckComplete: false
  property string errorKey: ""

  readonly property var bluetoothAdapter: Bluetooth.defaultAdapter
  readonly property var audioSink: Pipewire.defaultAudioSink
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

  function open() {
    root.controller.show()
  }

  function close() {
    root.controller.hide()
  }

  function toggle() {
    if (root.opened) root.close()
    else root.open()
  }

  function switchPanel(direction) {
    if (root.bar && typeof root.bar.switchPanelFrom === "function")
      return root.bar.switchPanelFrom(root.hostWidget || root, direction)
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

  onOpenedChanged: {
    if (opened) {
      refreshNightlight()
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

  Process {
    id: nightlightStatusProcess
    command: ["omarchy", "toggle", "nightlight", "--status"]
    stdout: StdioCollector { id: nightlightStatusOutput }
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

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.hostWidget || root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: Style.space(360)
    contentHeight: panel.fittedContentHeight(content.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      ColumnLayout {
        id: content
        width: parent.width
        spacing: Style.space(12)

        ColumnLayout {
          Layout.fillWidth: true
          spacing: Style.space(3)

          Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: strings.t("panel.title")
            color: root.bar ? root.bar.foreground : Commons.Color.foreground
            font.family: root.bar ? root.bar.fontFamily : Style.font.family
            font.pixelSize: Style.font.subtitle
            font.bold: true
          }

          Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: strings.t("panel.subtitle")
            color: Commons.Color.muted
            font.family: root.bar ? root.bar.fontFamily : Style.font.family
            font.pixelSize: Style.font.bodySmall
          }
        }

        GridLayout {
          Layout.fillWidth: true
          columns: 2
          rowSpacing: Style.space(8)
          columnSpacing: Style.space(8)

          QuickTile {
            Layout.fillWidth: true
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

        Rectangle {
          Layout.fillWidth: true
          implicitHeight: Style.space(1)
          color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.12)
        }

        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(8)

          Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: strings.t("control.audio")
            color: root.bar ? root.bar.foreground : Commons.Color.foreground
            font.family: root.bar ? root.bar.fontFamily : Style.font.family
            font.pixelSize: Style.font.body
            font.bold: true
          }

          Text {
            textFormat: Text.PlainText
            text: root.audioAvailable
              ? Commons.I18n.formatNumber(Math.round(Math.min(1, root.audioVolume) * 100)) + "%"
              : strings.t("state.unavailable")
            color: Commons.Color.muted
            font.family: root.bar ? root.bar.fontFamily : Style.font.family
            font.pixelSize: Style.font.bodySmall
          }

          Button {
            text: root.audioMuted ? strings.t("audio.unmute") : strings.t("audio.mute")
            enabled: root.audioAvailable
            onClicked: if (root.audioAvailable) root.audioSink.audio.muted = !root.audioMuted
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
            radius: height / 2
            color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.18)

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

        Text {
          Layout.fillWidth: true
          visible: root.errorKey !== ""
          textFormat: Text.PlainText
          text: root.errorKey === "" ? "" : strings.t(root.errorKey)
          color: Commons.Color.urgent
          font.family: root.bar ? root.bar.fontFamily : Style.font.family
          font.pixelSize: Style.font.bodySmall
          wrapMode: Text.WordWrap
        }
      }
    }
  }

  Component.onCompleted: refreshNightlight()
}
