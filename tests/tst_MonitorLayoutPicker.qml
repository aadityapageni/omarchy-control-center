import QtQuick
import QtTest
import ".." as Plugin

TestCase {
  id: testCase
  name: "MonitorLayoutPicker"
  when: windowShown
  visible: true
  width: 400
  height: 100

  Component {
    id: pickerComponent
    Plugin.MonitorLayoutPicker {
      width: 380
      strings: ({ t: function(key) { return key } })
    }
  }
  SignalSpy { id: selectionSpy; signalName: "selected" }

  function test_layout_selection_and_unavailable_hdmi() {
    var picker = createTemporaryObject(pickerComponent, testCase, { laptopAvailable: true })
    var laptop = findChild(picker, "monitorLayout_laptop")
    var right = findChild(picker, "monitorLayout_right")
    verify(laptop.enabled)
    verify(!right.enabled)
    picker.hdmiAvailable = true
    picker.currentLayout = "left"
    verify(findChild(picker, "monitorLayout_left").active)
    verify(right.enabled)
    selectionSpy.target = picker
    mouseClick(right)
    compare(selectionSpy.count, 1)
    compare(selectionSpy.signalArguments[0][0], "right")
    picker.busy = true
    verify(!laptop.enabled && !right.enabled)
  }
}
