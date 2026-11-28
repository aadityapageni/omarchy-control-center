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
}
