import QtQuick
import QtQuick.Layouts
import QtTest
import ".." as Plugin

TestCase {
  id: testCase
  name: "ExpandableSection"
  when: windowShown
  visible: true
  width: 200
  height: 200

  Component {
    id: layoutComponent
    ColumnLayout {
      width: 200
      Plugin.ExpandableSection {
        objectName: "section"
        Layout.fillWidth: true
        expandedHeight: 80
      }
    }
  }

  function test_expands_and_collapses_smoothly() {
    var layout = createTemporaryObject(layoutComponent, testCase)
    var section = findChild(layout, "section")
    compare(section.height, 0)
    verify(!section.enabled)
    section.expanded = true
    tryVerify(function() { return section.height > 0 && section.height < 80 })
    tryCompare(section, "height", 80)
    verify(section.enabled)
    section.expanded = false
    verify(!section.enabled)
    tryVerify(function() { return section.height > 0 && section.height < 80 })
    tryCompare(section, "height", 0)
  }
}
