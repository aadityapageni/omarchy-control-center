import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.Commons as Commons
import qs.Commons

Controls.Button {
  id: root

  property string glyph: ""
  property bool primary: false

  Layout.fillWidth: true
  Layout.preferredHeight: Style.space(58)
  Layout.minimumWidth: 0
  padding: 0
  hoverEnabled: true

  background: Rectangle {
    radius: Math.max(Style.cornerRadius, Style.space(12))
    color: root.primary
      ? (root.down ? Qt.darker(Commons.Color.accent, 1.12) : Commons.Color.accent)
      : Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b,
                root.down ? 0.2 : root.hovered || root.activeFocus ? 0.14 : 0.08)
    opacity: root.enabled || root.primary ? 1 : 0.45
  }

  contentItem: ColumnLayout {
    spacing: Style.space(3)
    opacity: root.enabled || root.primary ? 1 : 0.5

    Item { Layout.fillHeight: true }

    Text {
      Layout.alignment: Qt.AlignHCenter
      textFormat: Text.PlainText
      text: root.glyph
      color: root.primary ? Commons.Color.background : Commons.Color.foreground
      font.family: "CaskaydiaMono Nerd Font"
      font.pixelSize: Style.space(17)
    }

    Text {
      Layout.fillWidth: true
      horizontalAlignment: Text.AlignHCenter
      textFormat: Text.PlainText
      text: root.text
      color: root.primary ? Commons.Color.background : Commons.Color.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      font.bold: root.primary
      elide: Text.ElideRight
    }

    Item { Layout.fillHeight: true }
  }
}
