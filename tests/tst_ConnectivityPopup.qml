import QtQuick
import QtQuick.Controls
import QtTest
import ".."

TestCase {
  id: testCase
  name: "ConnectivityPopup"
  when: windowShown
  visible: true
  width: 400
  height: 600
  property int selections: 0

  Component {
    id: popupComponent
    ConnectivityPopup {
      parent: testCase
      title: "Networks"
      Item {
        objectName: "wifiPage"
        Button {
          objectName: "selectWifi"
          text: "Connect"
          onClicked: testCase.selections++
        }
      }
      Item {
        objectName: "bluetoothPage"
        Button {
          objectName: "selectBluetooth"
          text: "Connect"
          onClicked: testCase.selections++
        }
      }
      Item {
        objectName: "vpnPage"
        Button {
          objectName: "selectVpn"
          text: "Connect"
          onClicked: testCase.selections++
        }
      }
    }
  }

  function test_page_selection_and_dismissal() {
    var popup = createTemporaryObject(popupComponent, testCase)
    popup.open()
    tryCompare(popup, "opened", true)
    var wifi = findChild(popup.contentItem, "wifiPage")
    var bluetooth = findChild(popup.contentItem, "bluetoothPage")
    verify(wifi !== null)
    verify(bluetooth !== null)
    verify(wifi.visible)
    verify(!bluetooth.visible)
    mouseClick(findChild(wifi, "selectWifi"))
    compare(testCase.selections, 1)
    popup.currentIndex = 1
    tryVerify(function() { return bluetooth.visible && !wifi.visible })
    mouseClick(findChild(bluetooth, "selectBluetooth"))
    compare(testCase.selections, 2)
    var vpn = findChild(popup, "vpnPage")
    popup.currentIndex = 2
    tryVerify(function() { return vpn.visible && !bluetooth.visible })
    mouseClick(findChild(vpn, "selectVpn"))
    compare(testCase.selections, 3)
    keyClick(Qt.Key_Escape)
    tryCompare(popup, "opened", false)
    popup.open()
    tryCompare(popup, "opened", true)
    mouseClick(testCase, 1, 1)
    tryCompare(popup, "opened", false)
  }
}
