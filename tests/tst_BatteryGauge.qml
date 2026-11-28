import QtQuick
import QtTest
import ".." as Plugin

TestCase {
  id: testCase
  name: "BatteryGauge"
  when: windowShown
  visible: true
  width: 100
  height: 100

  Component { id: gaugeComponent; Plugin.BatteryGauge {} }
  SignalSpy { id: clickSpy; signalName: "clicked" }

  function test_ring_and_click() {
    var gauge = createTemporaryObject(gaugeComponent, testCase, {
      batteryAvailable: true, percent: 25, pluggedIn: true
    })
    clickSpy.target = gauge
    wait(80)
    var quarter = grabImage(gauge)
    verify(quarter.green(34, 18) > quarter.red(34, 18))
    verify(Math.abs(quarter.green(18, 34) - quarter.red(18, 34)) < 10)

    gauge.percent = 100
    wait(80)
    var full = grabImage(gauge)
    verify(full.green(18, 34) > full.red(18, 34))
    mouseClick(gauge)
    compare(clickSpy.count, 1)

    gauge.pluggedIn = false
    compare(gauge.indicatorColor, Qt.color("orange"))
    gauge.batteryAvailable = false
    compare(gauge.fraction, 0)
  }

  function test_icon_is_visually_centered() {
    var gauge = createTemporaryObject(gaugeComponent, testCase, {
      batteryAvailable: true, percent: 5, pluggedIn: true
    })
    for (var percent of [5, 25, 50, 75, 95]) {
      gauge.percent = percent
      wait(80)
      var image = grabImage(gauge)
      var left = image.width, right = -1, top = image.height, bottom = -1
      for (var y = 6; y < image.height - 6; y++) {
        for (var x = 6; x < image.width - 6; x++) {
          var dx = x + 0.5 - image.width / 2
          var dy = y + 0.5 - image.height / 2
          if (dx * dx + dy * dy > 12 * 12) continue
          if (image.green(x, y) - image.red(x, y) < 20) continue
          left = Math.min(left, x)
          right = Math.max(right, x)
          top = Math.min(top, y)
          bottom = Math.max(bottom, y)
        }
      }
      verify(right >= left && bottom >= top, "Battery icon is visible at " + percent + "%")
      verify(Math.abs((left + right + 1) / 2 - image.width / 2) <= 1,
        "Battery icon is horizontally centered at " + percent + "%")
      verify(Math.abs((top + bottom + 1) / 2 - image.height / 2) <= 1,
        "Battery icon is vertically centered at " + percent + "%")
    }
  }
}
