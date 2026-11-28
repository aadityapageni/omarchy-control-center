pragma Singleton
import QtQuick

QtObject {
  readonly property color foreground: "white"
  readonly property color background: "black"
  readonly property color accent: "orange"
  readonly property color urgent: "red"
  readonly property var popups: ({ background: "#111111", border: "#444444" })
}
