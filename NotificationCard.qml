import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Commons as Commons
import qs.Commons

Rectangle {
  id: root

  property var row: ({ app: "", appIcon: "", glyph: "", summary: "", body: "" })
  property color fill: "transparent"
  property int maxLines: 0

  readonly property string iconSource: {
    var name = String(row.appIcon || "")
    if (name === "") return ""
    if (name.charAt(0) === "/") return "file://" + name
    return Quickshell.iconPath(name, true)
  }
  readonly property bool hasImage: iconSource !== "" && badgeImage.status !== Image.Error

  implicitHeight: content.implicitHeight + Style.space(24)
  radius: Math.max(Style.cornerRadius, Style.space(12))
  color: fill

  RowLayout {
    id: content
    anchors.fill: parent
    anchors.margins: Style.space(12)
    spacing: Style.space(12)

    Rectangle {
      Layout.alignment: Qt.AlignTop
      Layout.preferredWidth: Style.space(36)
      Layout.preferredHeight: Style.space(36)
      radius: width / 2
      color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g,
                     Commons.Color.foreground.b, 0.1)

      Image {
        id: badgeImage
        anchors.centerIn: parent
        width: Style.space(22)
        height: Style.space(22)
        visible: root.hasImage
        source: root.iconSource
        sourceSize: Qt.size(width * 2, height * 2)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
      }

      Text {
        anchors.centerIn: parent
        visible: !root.hasImage
        textFormat: Text.PlainText
        text: String(root.row.glyph || "") !== "" ? String(root.row.glyph)
          : String(root.row.app || "?").charAt(0).toUpperCase()
        color: Commons.Color.accent
        font.family: String(root.row.glyph || "") !== "" ? "CaskaydiaMono Nerd Font" : Style.font.family
        font.pixelSize: Style.space(16)
        font.bold: true
      }
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: Style.space(3)

      Text {
        Layout.fillWidth: true
        visible: root.row.app !== ""
        textFormat: Text.PlainText
        text: root.row.app
        color: Commons.Color.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        elide: Text.ElideRight
      }

      Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        text: root.row.summary
        color: Commons.Color.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        font.bold: true
        wrapMode: Text.WordWrap
        maximumLineCount: root.maxLines > 0 ? root.maxLines : 100
        elide: Text.ElideRight
      }

      Text {
        Layout.fillWidth: true
        visible: root.row.body !== ""
        textFormat: Text.PlainText
        text: root.row.body
        color: Commons.Color.foreground
        opacity: 0.85
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        wrapMode: Text.WordWrap
        maximumLineCount: root.maxLines > 0 ? root.maxLines : 100
        elide: Text.ElideRight
      }
    }
  }
}
