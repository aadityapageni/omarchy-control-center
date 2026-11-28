import QtQuick
import QtTest
import ".." as Plugin

TestCase {
  id: testCase
  name: "ActionChip"
  when: windowShown
  visible: true
  width: 120
  height: 80

  Component { id: chipComponent; Plugin.ActionChip { width: 100; height: 58 } }

  function test_active_disabled_chip_stays_highlighted() {
    var chip = createTemporaryObject(chipComponent, testCase, { enabled: false })
    verify(chip.background.color.toString() !== Qt.color("orange").toString())
    compare(chip.background.opacity, 0.45)
    compare(chip.contentItem.opacity, 0.5)
    chip.primary = true
    compare(chip.background.color, Qt.color("orange"))
    compare(chip.background.opacity, 1)
    compare(chip.contentItem.opacity, 1)
    chip.primary = false
    verify(chip.background.color.toString() !== Qt.color("orange").toString())
    compare(chip.background.opacity, 0.45)
    compare(chip.contentItem.opacity, 0.5)
  }
}
