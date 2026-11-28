import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io
import qs.Commons as Commons
import qs.Commons
import "SystemMetricsModel.js" as Metrics

Item {
  id: root

  property bool active: false
  property var previousCpu: null
  property var cpu: null
  property var memory: null
  property var temperature: null
  property var disk: null
  property var strings

  implicitHeight: metricRow.implicitHeight

  function number(value, suffix) {
    return value === null ? "—" : Commons.I18n.formatNumber(value) + suffix
  }

  function freeSpace(value) {
    return value === null || value === undefined ? "—"
      : Commons.I18n.formatNumber(value / 1048576, 1) + " GiB"
  }

  function refresh() {
    if (!cpuProcess.running) cpuProcess.running = true
    if (!diskProcess.running) diskProcess.running = true
    if (!temperatureProcess.running) temperatureProcess.running = true
  }

  Timer {
    interval: 5000
    repeat: true
    running: root.active
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  onActiveChanged: if (!active) {
    previousCpu = null
    cpu = null
  }

  Process {
    id: cpuProcess
    command: ["cat", "/proc/stat", "/proc/meminfo"]
    stdout: StdioCollector { id: cpuOutput; waitForEnd: true }
    onExited: function(exitCode) {
      var result = exitCode === 0 ? Metrics.parseCpuAndMemory(cpuOutput.text) : { cpu: null, memory: null }
      root.cpu = Metrics.cpuPercent(root.previousCpu, result.cpu)
      root.previousCpu = result.cpu
      root.memory = result.memory
    }
    function onErrorOccurred(error) {
      root.previousCpu = null
      root.cpu = null
      root.memory = null
    }
  }

  Process {
    id: diskProcess
    command: ["df", "-k", "--output=avail", "--", "/", "/home"]
    stdout: StdioCollector { id: diskOutput; waitForEnd: true }
    onExited: function(exitCode) {
      root.disk = exitCode === 0 ? Metrics.parseFreeSpace(diskOutput.text) : null
    }
    function onErrorOccurred(error) { root.disk = null }
  }

  Process {
    id: temperatureProcess
    command: ["sensors", "-j"]
    stdout: StdioCollector { id: temperatureOutput; waitForEnd: true }
    onExited: function(exitCode) {
      root.temperature = exitCode === 0 ? Metrics.packageTemperature(temperatureOutput.text) : null
    }
    function onErrorOccurred(error) { root.temperature = null }
  }

  RowLayout {
    id: metricRow
    anchors.left: parent.left
    anchors.right: parent.right
    spacing: Style.space(4)

    Repeater {
      model: [
        { icon: "\uf2db", label: root.strings.t("metrics.cpu"), value: root.number(root.cpu, "%") },
        { icon: "\uf2c9", label: root.strings.t("metrics.temperature"), value: root.number(root.temperature, "°C") },
        { icon: "\uf538", label: root.strings.t("metrics.memory"), value: root.number(root.memory, "%") },
        { icon: "\uf0a0", label: root.strings.t("metrics.root"), value: root.freeSpace(root.disk ? root.disk.root : null) },
        { icon: "\uf015", label: root.strings.t("metrics.home"), value: root.freeSpace(root.disk ? root.disk.home : null) }
      ]

      ColumnLayout {
        required property var modelData
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: Style.space(2)
        Accessible.role: Accessible.StaticText
        Accessible.name: modelData.label + ": " + (modelData.value === "—"
          ? root.strings.t("state.unavailable") : modelData.value)

        RowLayout {
          Layout.alignment: Qt.AlignHCenter
          spacing: Style.space(3)

          Text {
            textFormat: Text.PlainText
            text: modelData.icon
            color: Commons.Color.accent
            font.family: "CaskaydiaMono Nerd Font"
            font.pixelSize: Style.space(12)
          }

          Text {
            textFormat: Text.PlainText
            text: modelData.label
            color: Commons.Color.foreground
            opacity: 0.75
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
          }
        }

        Text {
          Layout.fillWidth: true
          horizontalAlignment: Text.AlignHCenter
          textFormat: Text.PlainText
          text: modelData.value
          color: Commons.Color.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          elide: Text.ElideRight
        }
      }
    }
  }
}
