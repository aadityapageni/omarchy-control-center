pragma Singleton
import QtQuick

QtObject {
  readonly property int cornerRadius: 8
  readonly property int normalBorderWidth: 1
  readonly property var font: ({ family: "sans-serif", body: 14, bodySmall: 12, title: 16 })
  function space(value) { return value }
  function duration(value) { return value }
}
