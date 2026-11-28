import QtQuick
import qs.Commons

Item {
  id: root

  property bool expanded: false
  property real expandedHeight: 0
  default property alias content: contents.data

  implicitHeight: expanded ? expandedHeight : 0
  enabled: expanded
  clip: true

  Behavior on implicitHeight {
    NumberAnimation {
      duration: Style.duration(root.expanded ? 180 : 120)
      easing.type: Easing.OutCubic
    }
  }

  Item {
    id: contents
    width: root.width
    height: root.expandedHeight
  }
}
