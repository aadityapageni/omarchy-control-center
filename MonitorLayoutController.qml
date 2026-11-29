import QtQuick
import Quickshell
import Quickshell.Io
import "ControlCenterModel.js" as Model

Item {
  id: root

  property var snapshot: null
  property string errorKey: ""
  property string pendingLayout: ""
  property string phase: ""
  property var commands: []
  property string laptopName: ""
  property string monitorName: ""
  property int verifyAttempts: 0
  property int requestId: 0
  property string pendingRequest: ""
  readonly property string runtimeDir: String(Quickshell.env("XDG_RUNTIME_DIR") || "")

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
    pendingRequest = ""
    ipcTimeout.stop()
    Qt.callLater(refresh)
  }

  function send(method, params) {
    if (!backendSocket.connected) {
      fail("display.layoutFailed")
      return
    }
    requestId++
    pendingRequest = String(requestId)
    backendSocket.write(JSON.stringify({
      type: "request", protocol_version: 1, id: pendingRequest,
      method: method, params: params || {}
    }) + "\n")
    backendSocket.flush()
    ipcTimeout.restart()
  }

  function handleMessage(line) {
    var message
    try { message = JSON.parse(line) } catch (error) {
      if (busy) fail("display.layoutFailed")
      return
    }
    if (!message || message.type !== "response" || String(message.id) !== pendingRequest) return
    ipcTimeout.stop()
    pendingRequest = ""
    if (message.error) {
      console.warn("Display layout manager: " + String(message.error.message || "request failed"))
      fail("display.layoutFailed")
      return
    }
    if (phase === "editor") {
      var profile = Model.monitorLayoutProfile(snapshot, message.result && message.result.profile, pendingLayout)
      if (!profile) {
        fail("display.layoutUnavailable")
        return
      }
      phase = "preview"
      send("preview", { profile: profile, timeout_seconds: 30, save_on_commit: false })
    } else if (phase === "preview") {
      var transactionId = message.result && message.result.id
      if (!transactionId) {
        fail("display.layoutFailed")
        return
      }
      phase = "confirm"
      send("confirm", { transaction_id: transactionId })
    } else if (phase === "confirm") {
      phase = "verifyApplied"
      verifyAttempts = 0
      verifyTimer.restart()
    }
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

  function applyWithoutManager() {
    var enable = Model.monitorLayoutEnableCommands(snapshot, pendingLayout)
    if (enable === null) {
      fail("display.layoutUnavailable")
      return
    }
    commands = enable
    phase = "enable"
    nextCommand()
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
      if (backendSocket.connected) {
        phase = "editor"
        send("editor_state")
        return
      }
      if (runtimeDir === "") applyWithoutManager()
      else {
        phase = "checkManager"
        managerCheck.running = true
      }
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

  Component.onCompleted: {
    refresh()
    if (runtimeDir !== "") backendSocket.connected = true
  }

  Socket {
    id: backendSocket
    path: root.runtimeDir + "/hyprmoncfgd.sock"
    connected: false
    parser: SplitParser {
      splitMarker: "\n"
      onRead: function(line) { root.handleMessage(line) }
    }
    onError: function(error) { connected = false }
    onConnectedChanged: {
      if (!connected && root.pendingRequest !== "") root.fail("display.layoutFailed")
    }
  }

  Timer {
    interval: 2000
    repeat: true
    running: root.runtimeDir !== "" && !backendSocket.connected
    onTriggered: backendSocket.connected = true
  }

  Timer {
    id: ipcTimeout
    interval: 30000
    onTriggered: root.fail("display.layoutFailed")
  }

  Timer {
    id: verifyTimer
    interval: 250
    onTriggered: root.refresh()
  }

  Timer {
    interval: 5000
    repeat: true
    running: !root.busy
    onTriggered: root.refresh()
  }

  Process {
    id: managerCheck
    command: ["test", "-S", root.runtimeDir + "/hyprmoncfgd.sock"]
    onExited: function(exitCode) {
      if (exitCode === 0) root.fail("display.layoutManagerUnavailable")
      else if (exitCode === 1) root.applyWithoutManager()
      else root.fail("display.layoutFailed")
    }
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
