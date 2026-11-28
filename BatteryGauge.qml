import QtQuick
import QtQuick.Controls as Controls
import qs.Commons as Commons
import qs.Commons

Controls.Button {
  id: root

  property int percent: -1
  property bool batteryAvailable: false
  property bool pluggedIn: false
  property bool expanded: false
  property string accessibleLabel: ""
  readonly property real fraction: batteryAvailable ? Math.max(0, Math.min(100, percent)) / 100 : 0
  readonly property color indicatorColor: pluggedIn && batteryAvailable ? "#49c975"
    : batteryAvailable && percent <= 15 ? Commons.Color.urgent : Commons.Color.accent

  implicitWidth: Style.space(36)
  implicitHeight: Style.space(36)
  padding: 0
  hoverEnabled: true
  Accessible.name: accessibleLabel
  Accessible.checkable: true
  Accessible.checked: expanded
  onFractionChanged: ring.requestPaint()
  onIndicatorColorChanged: ring.requestPaint()

  Connections {
    target: Commons.Color
    function onForegroundChanged() { ring.requestPaint() }
  }

  background: Item {
    Rectangle {
      anchors.fill: parent
      radius: width / 2
      color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g,
                     Commons.Color.foreground.b, root.hovered || root.activeFocus ? 0.18 : 0.1)
    }

    Canvas {
      id: ring
      anchors.fill: parent
      onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        var lineWidth = Style.space(2.5)
        var radius = Math.max(0, Math.min(width, height) / 2 - lineWidth / 2)
        ctx.lineWidth = lineWidth
        ctx.lineCap = "round"
        ctx.strokeStyle = Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g,
                                  Commons.Color.foreground.b, 0.25)
        ctx.beginPath()
        ctx.arc(width / 2, height / 2, radius, 0, Math.PI * 2)
        ctx.stroke()
        if (root.fraction > 0) {
          ctx.strokeStyle = root.indicatorColor
          ctx.beginPath()
          ctx.arc(width / 2, height / 2, radius, -Math.PI / 2,
                  -Math.PI / 2 + root.fraction * Math.PI * 2)
          ctx.stroke()
        }
      }
    }
  }

  contentItem: Item {
    FontMetrics {
      id: iconMetrics
      font: icon.font
    }

    Text {
      id: icon
      readonly property rect inkBounds: iconMetrics.tightBoundingRect(text)
      x: (parent.width - inkBounds.width) / 2 - inkBounds.x
      y: (parent.height - inkBounds.height) / 2 - baselineOffset - inkBounds.y
      textFormat: Text.PlainText
      text: root.percent > 85 ? "\uf240"
        : root.percent > 60 ? "\uf241"
        : root.percent > 35 ? "\uf242"
        : root.percent > 10 ? "\uf243" : "\uf244"
      color: root.indicatorColor
      font.family: "CaskaydiaMono Nerd Font"
      font.pixelSize: Style.space(16)
    }
  }
}
