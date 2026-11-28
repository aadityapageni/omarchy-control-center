import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.Commons as Commons
import qs.Commons
import qs.Ui

Controls.Button {
  id: root

  property string title: ""
  property string status: ""
  property string symbol: ""
  property bool active: false

  implicitWidth: Style.space(120)
  implicitHeight: Style.space(72)
  padding: Style.space(9)
  hoverEnabled: true

  background: BorderSurface {
    color: root.down
      ? Style.pressedFillFor(Commons.Color.foreground, Commons.Color.accent)
      : root.active
        ? Style.selectedFillFor(Commons.Color.foreground, Commons.Color.accent)
        : root.hovered
          ? Style.hoverFillFor(Commons.Color.foreground, Commons.Color.accent)
          : Style.normalFillFor(Commons.Color.foreground, Commons.Color.accent)
    radius: Style.cornerRadius
    borderSpec: Border.controlSpec(
      root.active ? "selected" : (root.hovered ? "hover-cursor" : "normal"),
      Commons.Color.foreground,
      Commons.Color.accent
    )
  }

  contentItem: RowLayout {
    spacing: Style.space(7)

    Text {
      Layout.alignment: Qt.AlignVCenter
      textFormat: Text.PlainText
      text: root.symbol
      color: root.active ? Commons.Color.accent
        : (root.enabled ? Commons.Color.foreground : Commons.Color.muted)
      font.family: Style.font.family
      font.pixelSize: Style.font.title
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: Style.space(3)

      Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        text: root.title
        color: root.enabled ? Commons.Color.foreground : Commons.Color.muted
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
