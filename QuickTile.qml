import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons as Commons
import qs.Commons

Button {
  id: root

  property string title: ""
  property string status: ""
  property string symbol: ""
  property bool active: false

  implicitWidth: Style.space(158)
  implicitHeight: Style.space(78)
  padding: Style.space(12)
  hoverEnabled: true

  background: Rectangle {
    color: root.active
      ? Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.18)
      : Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.055)
    radius: Style.space(10)
    border.width: Style.space(1)
    border.color: root.active
      ? Commons.Color.accent
      : Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.12)
  }

  contentItem: RowLayout {
    spacing: Style.space(10)

    Text {
      Layout.alignment: Qt.AlignVCenter
      textFormat: Text.PlainText
      text: root.symbol
      color: root.active ? Commons.Color.accent : Commons.Color.foreground
      font.pixelSize: Style.font.title
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: Style.space(3)

      Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        text: root.title
        color: Commons.Color.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
        elide: Text.ElideRight
      }

      Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        text: root.status
        color: Commons.Color.muted
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        elide: Text.ElideRight
      }
    }
  }
}
