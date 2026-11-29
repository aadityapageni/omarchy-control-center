import QtQuick
import Quickshell.Io
import "ControlCenterModel.js" as Model

Item {
  id: root

  property bool watching: false
  property var snapshot: null
  property string errorKey: ""
  property string pendingLayout: ""
  property string phase: ""
  property var commands: []
  property string laptopName: ""
  property string monitorName: ""
  property int verifyAttempts: 0

  readonly property bool busy: pendingLayout !== ""
  readonly property string currentLayout: Model.monitorLayoutCurrent(snapshot)
  readonly property bool laptopAvailable: !!snapshot && !snapshot.ambiguous && !!snapshot.laptop
  readonly property bool hdmiAvailable: laptopAvailable && !!snapshot.monitor

  function refresh() {
    if (!readProcess.running) readProcess.running = true
  }

  function applyLayout(layout) {
    if (busy || ["left", "right", "above", "laptop", "monitor"].indexOf(layout) < 0) return
    errorKey = ""
    pendingLayout = layout
    phase = "prepare"
    refresh()
  }

  function fail(key) {
    errorKey = key
    pendingLayout = ""
    phase = ""
    commands = []
    Qt.callLater(refresh)
  }

  function nextCommand() {
    if (commands.length === 0) {
      phase = phase === "enable" ? "verifyEnabled" : "verifyApplied"
      verifyAttempts = 0
      verifyTimer.restart()
      return
    }
    var remaining = commands.slice()
    var command = remaining.shift()
    commands = remaining
    actionProcess.command = ["timeout", "4"].concat(command)
    actionProcess.running = true
  }

  function processSnapshot() {
    if (phase === "prepare") {
      if (!snapshot || snapshot.ambiguous || !snapshot.laptop
          || (pendingLayout !== "laptop" && !snapshot.monitor)) {
        fail("display.layoutUnavailable")
        return
      }
      if ((snapshot.laptop.mirrorOf && snapshot.laptop.mirrorOf !== "none")
          || (snapshot.monitor && snapshot.monitor.mirrorOf && snapshot.monitor.mirrorOf !== "none")) {
        fail("display.layoutMirrored")
        return
      }
      laptopName = snapshot.laptop.name
      monitorName = snapshot.monitor ? snapshot.monitor.name : ""
      var enable = Model.monitorLayoutEnableCommands(snapshot, pendingLayout)
      if (enable === null) {
        fail("display.layoutUnavailable")
        return
      }
      commands = enable
      phase = "enable"
      nextCommand()
      return
    }
    if (phase === "verifyEnabled") {
      if (!snapshot || snapshot.ambiguous || !snapshot.laptop || snapshot.laptop.name !== laptopName
          || (snapshot.monitor ? snapshot.monitor.name : "") !== monitorName) {
        fail("display.layoutUnavailable")
        return
      }
      var result = Model.monitorLayoutCommands(snapshot, pendingLayout)
      if (result === null) {
        if (++verifyAttempts < 8) {
          verifyTimer.restart()
          return
        }
        fail("display.layoutFailed")
        return
      }
      commands = result
      phase = "apply"
      nextCommand()
      return
    }
    if (phase === "verifyApplied") {
      if (!snapshot || snapshot.ambiguous || !snapshot.laptop || snapshot.laptop.name !== laptopName
          || (snapshot.monitor ? snapshot.monitor.name : "") !== monitorName) {
        fail("display.layoutUnavailable")
        return
      }
      if (currentLayout !== pendingLayout) {
        if (++verifyAttempts < 8) {
          verifyTimer.restart()
          return
        }
        fail("display.layoutFailed")
        return
      }
      pendingLayout = ""
      phase = ""
    }
  }

  onWatchingChanged: if (watching) refresh()

  Timer {
    id: verifyTimer
    interval: 250
    onTriggered: root.refresh()
  }

  Timer {
    interval: 5000
    repeat: true
    running: root.watching && !root.busy
    onTriggered: root.refresh()
  }

  Process {
    id: readProcess
    command: ["timeout", "4", "hyprctl", "-j", "monitors", "all"]
    stdout: StdioCollector { id: readOutput; waitForEnd: true }
    onExited: function(exitCode) {
      var result = exitCode === 0 ? Model.monitorLayoutSnapshot(readOutput.text) : null
      root.snapshot = result
      if (result === null) {
        if (root.busy) root.fail("display.layoutFailed")
        else root.errorKey = "display.layoutReadFailed"
        return
      }
      if (root.errorKey === "display.layoutReadFailed") root.errorKey = ""
      if (root.busy) root.processSnapshot()
    }
  }

  Process {
    id: actionProcess
    onExited: function(exitCode) {
      if (exitCode !== 0) root.fail("display.layoutFailed")
      else Qt.callLater(root.nextCommand)
    }
  }
}
