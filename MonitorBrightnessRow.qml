import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "ControlCenterModel.js" as Model

Item {
  id: root

  property var bar: null
  property string monitorName: ""
  property bool focused: false
  readonly property bool dragging: brightnessSlider.dragging
  property int percent: 0
  property bool available: false
  property string errorText: ""
  property int pendingPercent: 0
  property bool writeQueued: false

  implicitHeight: content.implicitHeight

  function refresh() {
    if (monitorName === "" || readProcess.running) return
    readProcess.command = ["omarchy", "brightness", "display", "--monitor", monitorName]
    readProcess.running = true
  }

  function queueBrightness(value) {
    if (!available) return
    percent = Model.clampPercent(value)
    pendingPercent = percent
    errorText = ""
    writeDebounce.restart()
  }

  function applyBrightness(value) {
    if (writeProcess.running) {
      writeQueued = true
      pendingPercent = value
      return
    }
    writeQueued = false
    var command = Model.brightnessCommand(monitorName, value)
    if (!command) return
    writeProcess.command = command
    writeProcess.running = true
  }

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  Timer {
    id: writeDebounce
    interval: 180
    repeat: false
    onTriggered: root.applyBrightness(root.pendingPercent)
  }

  Process {
    id: readProcess
    stdout: StdioCollector { id: readOutput; waitForEnd: true }
    onExited: function(exitCode) {
      var raw = String(readOutput.text || "").trim().replace(/%$/, "")
      var value = Number(raw)
      if (exitCode !== 0 || !isFinite(value) || value < 0 || value > 100) {
        root.available = false
        root.errorText = strings.t("error.brightnessStatus")
        return
      }
      root.percent = Math.round(value)
      root.available = true
      root.errorText = ""
    }
  }

  Process {
    id: writeProcess
    stdout: StdioCollector { waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode !== 0) root.errorText = strings.t("error.brightnessSet")
      if (root.writeQueued) {
        var next = root.pendingPercent
        root.writeQueued = false
        root.applyBrightness(next)
      }
    }
  }

  ColumnLayout {
    id: content
    anchors.left: parent.left
    anchors.right: parent.right
    spacing: Style.space(5)

    RowLayout {
      Layout.fillWidth: true
      spacing: Style.space(8)

      Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        text: root.monitorName
        color: Commons.Color.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
        elide: Text.ElideRight
      }

      Text {
        visible: root.focused
        textFormat: Text.PlainText
        text: strings.t("display.primary")
        color: Commons.Color.accent
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }

      Text {
        textFormat: Text.PlainText
        text: root.available
          ? Commons.I18n.formatNumber(root.percent) + "%"
          : strings.t("state.unavailable")
        color: Commons.Color.muted
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }

    Ui.PanelSlider {
      id: brightnessSlider
      bar: root.bar
      Layout.fillWidth: true
      minimum: 0
      maximum: 100
      step: 1
      integer: true
      value: root.percent
      enabled: root.available
      onMoved: function(value) { root.queueBrightness(value) }
      onReleased: function(value) {
        writeDebounce.stop()
        root.applyBrightness(Model.clampPercent(value))
      }
    }

    Text {
      Layout.fillWidth: true
      visible: root.errorText !== ""
      textFormat: Text.PlainText
      text: root.errorText
      color: Commons.Color.urgent
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      wrapMode: Text.WordWrap
    }
  }
}
