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
    picker.currentLayout = "laptop"
    selectionSpy.target = picker
    for (var i = 0; i < 4; i++) {
      var layout = ["right", "left", "above", "monitor"][i]
      var button = findChild(picker, "monitorLayout_" + layout)
      verify(!button.enabled)
      compare(button.background.opacity, 0.45)
      mouseClick(button)
    }
    compare(selectionSpy.count, 0)
    picker.hdmiAvailable = true
    picker.currentLayout = "left"
    verify(findChild(picker, "monitorLayout_left").active)
    verify(right.enabled)
    mouseClick(right)
    compare(selectionSpy.count, 1)
    compare(selectionSpy.signalArguments[0][0], "right")
    picker.busy = true
    verify(!laptop.enabled && !right.enabled)
  }
}
