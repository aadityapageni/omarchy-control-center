import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons as Commons
import qs.Commons

Popup {
  id: root

  property string title: ""
  property int currentIndex: 0
  default property alias pages: pageStack.data

  x: (parent.width - width) / 2
  y: (parent.height - height) / 2
  width: Math.max(1, parent.width - Style.space(24))
  height: Math.min(Style.space(560), Math.max(1, parent.height - Style.space(24)))
  padding: Style.space(16)
  modal: true
  dim: false
  focus: true
  closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

  background: Rectangle {
    radius: Math.max(Style.cornerRadius, Style.space(14))
    color: Commons.Color.popups.background
    border.width: Style.normalBorderWidth
    border.color: Commons.Color.popups.border
  }

  contentItem: ColumnLayout {
    spacing: Style.space(12)

    RowLayout {
      Layout.fillWidth: true

      Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        text: root.title
        color: Commons.Color.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.title
        font.bold: true
        elide: Text.ElideRight
      }

      IconButton {
        glyph: "\uf00d"
        onClicked: root.close()
      }
    }

    StackLayout {
      id: pageStack
      Layout.fillWidth: true
      Layout.fillHeight: true
      currentIndex: root.currentIndex
    }
  }
}
