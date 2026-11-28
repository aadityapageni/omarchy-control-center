import QtQuick
import QtQuick.Controls as Controls
import qs.Commons as Commons
import qs.Commons

Controls.Button {
  id: root

  property string glyph: ""

  implicitWidth: Style.space(34)
  implicitHeight: Style.space(34)
  padding: 0
  hoverEnabled: true

  background: Rectangle {
    radius: width / 2
    color: root.down
      ? Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.2)
      : root.hovered || root.activeFocus
        ? Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.12)
        : "transparent"
  }

  contentItem: Text {
    textFormat: Text.PlainText
    text: root.glyph
    color: Commons.Color.foreground
    opacity: root.enabled ? 0.9 : 0.4
    font.family: "CaskaydiaMono Nerd Font"
    font.pixelSize: Style.space(16)
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
  }
}
