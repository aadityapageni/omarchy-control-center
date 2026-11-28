import QtQuick
import Quickshell.Io
import "ControlCenterModel.js" as Model

QtObject {
  id: root

  property string historyPath
  property string clearedPath
  property var historyRows: []
  property var clearedRows: []
  property var pendingClearedRows: []
  property bool historyAvailable: true
  property bool clearStateReady: false
  property bool clearBusy: false
  property bool clearError: false
  readonly property var rows: Model.visibleNotifications(historyRows, clearedRows)

  function loadHistory(text) {
    var parsed = Model.notificationHistory(text)
    historyAvailable = parsed !== null
    historyRows = parsed === null ? [] : parsed
  }

  function clearAll() {
    if (!clearStateReady || !historyAvailable || clearBusy || rows.length === 0) return
    pendingClearedRows = historyRows.map(function(row) {
      return { key: row.key, closed_ts: row.closed_ts }
    })
    clearError = false
    clearBusy = true
    clearedFile.setText(JSON.stringify(pendingClearedRows) + "\n")
  }

  property FileView historyFile: FileView {
    path: root.historyPath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.loadHistory(text())
    onLoadFailed: function(error) {
      if (error === FileViewError.FileNotFound) root.loadHistory("")
      else {
        root.historyAvailable = false
        root.historyRows = []
      }
    }
  }

  property FileView clearedFile: FileView {
    id: clearedFile
    path: root.clearedPath
    atomicWrites: true
    printErrors: false
    onLoaded: {
      var parsed = Model.clearedNotifications(text())
      root.clearStateReady = parsed !== null
      root.clearError = parsed === null
      if (parsed !== null) root.clearedRows = parsed
    }
    onLoadFailed: function(error) {
      root.clearStateReady = error === FileViewError.FileNotFound
      root.clearError = !root.clearStateReady
    }
    onSaved: {
      root.clearedRows = root.pendingClearedRows
      root.clearBusy = false
      root.clearError = false
    }
    onSaveFailed: function(error) {
      root.clearBusy = false
      root.clearError = true
    }
  }
}
