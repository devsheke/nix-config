import QtQuick
import qs.Common
import qs.Modules.ControlCenter.Details
import qs.Modules.ControlCenter.Widgets
import qs.Widgets

Item {
    id: root
    property string kind: "wifi"
    property var host: null
    readonly property var detailItem: details.item
    readonly property bool dialogOpen: codecSelector.shown || portSelector.shown
    implicitHeight: kind === "wifi" || kind === "bluetooth" ? 360 : kind === "audio" || kind === "audioInput" ? 340 : details.item?.implicitHeight ?? 300
    Row {
        id: header
        width: parent.width
        height: 32
        visible: !!root.detailItem?.headerActions
        StyledText {
            width: Math.max(0, header.width - actions.width - 8)
            text: root.detailItem?.title ?? ""
            elide: Text.ElideRight
            anchors.verticalCenter: parent.verticalCenter
        }
        Item {
            id: actions
            width: root.detailItem?.headerActions?.implicitWidth ?? 0
            height: header.height
            Binding {
                target: root.detailItem?.headerActions ?? null
                property: "parent"
                value: actions
            }
        }
    }
    Loader {
        id: details
        width: parent.width
        y: header.visible ? header.height + 8 : 0
        height: root.implicitHeight - y
        sourceComponent: root.kind === "wifi" ? network : root.kind === "bluetooth" ? bluetooth : root.kind === "audio" ? audio : root.kind === "audioInput" ? inputAudio : root.kind === "hotspot" ? hotspot : root.kind === "vpn" ? vpn : root.kind === "battery" ? battery : brightness
    }
    Component {
        id: network
        NetworkDetail {
            selectedType: "wifi"
            transientSurfaceTracker: root.host?.transientSurfaceTracker ?? null
        }
    }
    Component {
        id: bluetooth
        BluetoothDetail {
            transientSurfaceTracker: root.host?.transientSurfaceTracker ?? null
            onShowCodecSelector: device => codecSelector.show(device)
        }
    }
    Component {
        id: audio
        AudioOutputDetail {
            onShowPortSelector: node => portSelector.show(node)
        }
    }
    Component {
        id: inputAudio
        AudioInputDetail {
        }
    }
    Component { id: hotspot; RoseHotspot {} }
    Component { id: vpn; VpnDetailContent { parentPopout: root.host } }
    Component { id: battery; BatteryDetail {} }
    Component { id: brightness; BrightnessDetail {} }
    BluetoothCodecSelector { id: codecSelector; anchors.fill: parent; z: 10 }
    AudioPortSelector { id: portSelector; anchors.fill: parent; z: 10 }
}
