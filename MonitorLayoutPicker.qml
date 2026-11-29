import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.Commons as Commons
import qs.Commons

RowLayout {
  id: root

  property var strings
  property string currentLayout: ""
  property bool laptopAvailable: false
  property bool hdmiAvailable: false
  property bool busy: false
  signal selected(string layout)

  spacing: Style.space(6)

  Repeater {
    model: [
      { layout: "right", label: "display.layoutRight" },
      { layout: "left", label: "display.layoutLeft" },
      { layout: "above", label: "display.layoutAbove" },
      { layout: "monitor", label: "display.layoutMonitor" },
      { layout: "laptop", label: "display.layoutLaptop" }
    ]

    Controls.Button {
      id: button
      required property var modelData
      readonly property bool active: root.currentLayout === modelData.layout
      objectName: "monitorLayout_" + modelData.layout

      Layout.fillWidth: true
      Layout.minimumWidth: 0
      Layout.preferredHeight: Style.space(52)
      padding: 0
      hoverEnabled: true
      enabled: !root.busy && (modelData.layout === "laptop" ? root.laptopAvailable : root.hdmiAvailable)
      Accessible.name: root.strings ? root.strings.t(modelData.label) : ""
      Controls.ToolTip.visible: hovered && !!root.strings
      Controls.ToolTip.delay: 500
      Controls.ToolTip.text: root.strings ? root.strings.t(modelData.label) : ""

      background: Rectangle {
        radius: Math.max(Style.cornerRadius, Style.space(12))
        color: button.active ? Commons.Color.accent
          : Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g,
                    Commons.Color.foreground.b, button.down ? 0.2 : button.hovered ? 0.14 : 0.08)
        opacity: button.enabled || button.active ? 1 : 0.45
      }

      contentItem: Item {
        opacity: button.enabled || button.active ? 1 : 0.5

        Item {
          anchors.centerIn: parent
          width: Style.space(48)
          height: Style.space(36)

          Rectangle {
            visible: button.modelData.layout !== "monitor"
            width: Style.space(20)
            height: Style.space(14)
            x: button.modelData.layout === "left" ? Style.space(26)
              : button.modelData.layout === "right" ? Style.space(2) : Style.space(14)
            y: button.modelData.layout === "above" ? Style.space(21) : Style.space(11)
            radius: Style.space(2)
            color: "transparent"
            border.width: 1
            border.color: button.active ? Commons.Color.background : Commons.Color.foreground
            Text {
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: "L"
              font.family: Style.font.family
              font.pixelSize: Style.space(9)
              font.bold: true
              color: button.active ? Commons.Color.background : Commons.Color.foreground
            }
          }

          Rectangle {
            visible: button.modelData.layout !== "laptop"
            width: Style.space(20)
            height: Style.space(14)
            x: button.modelData.layout === "right" ? Style.space(26)
              : button.modelData.layout === "left" ? Style.space(2) : Style.space(14)
            y: button.modelData.layout === "above" ? Style.space(2) : Style.space(11)
            radius: Style.space(2)
            color: "transparent"
            border.width: 1
            border.color: button.active ? Commons.Color.background : Commons.Color.foreground
            Text {
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: "M"
              font.family: Style.font.family
              font.pixelSize: Style.space(9)
              font.bold: true
              color: button.active ? Commons.Color.background : Commons.Color.foreground
            }
          }
        }
      }

      onClicked: root.selected(modelData.layout)
    }
  }
}
