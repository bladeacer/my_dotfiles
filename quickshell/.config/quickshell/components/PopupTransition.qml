import QtQuick
import "../theme"

// Shared popup open/close transition helper.
//
// Hosts the transition ShaderEffect and the open/close NumberAnimation pair
// previously duplicated in each popup Component in shell.qml. The owning
// popup container calls playOpen() on creation and startClose(callback) to
// animate out; shell.qml's loaders only touch PopupTransition through these
// two entry points.
//
// Per-popup choices are parameterized:
//   - shaderPath: dissolve (default), crtwipe, signallock, fade
//   - openDuration / closeDuration
//   - closeDirection: 1.0 normally; 0.0 for the signallock shader (wifi),
//     which animates direction as part of the effect.
Item {
    id: root

    property string shaderPath: Qt.resolvedUrl("../shaders/transition_dissolve.frag.qsb")
    property int openDuration: Theme.openDur
    property int closeDuration: Theme.closeDur
    property real closeDirection: 1.0

    readonly property real transitionProgress: animProgress
    readonly property bool playingTransition: playing
    property bool playing: false
    property real animProgress: 1
    property real transitionDirection: 1.0
    property var closeCallback: null

    function playOpen() {
        if (closeAnim.running) closeAnim.stop()
        playing = true
        transitionDirection = 1.0
        animProgress = 0
        openAnim.start()
    }

    function startClose(callback) {
        if (openAnim.running) openAnim.stop()
        transitionDirection = closeDirection
        closeCallback = callback
        playing = true
        animProgress = 1
        closeAnim.start()
    }

    ShaderEffect {
        anchors.fill: parent
        visible: root.playing
        property real progress: root.animProgress
        property real direction: root.transitionDirection
        property color transBgColor: Theme.widgetBg
        fragmentShader: root.shaderPath
    }

    NumberAnimation on animProgress {
        id: openAnim
        from: 0; to: 1; duration: root.openDuration
        easing.type: Easing.OutCubic
        onFinished: {
            root.playing = false
            root.animProgress = 1
            root.transitionDirection = 1.0
        }
    }

    NumberAnimation on animProgress {
        id: closeAnim
        from: 1; to: 0; duration: root.closeDuration
        easing.type: Easing.InCubic
        onFinished: {
            if (root.closeCallback) {
                var cb = root.closeCallback
                root.closeCallback = null
                cb()
            }
        }
    }

    // Animate in on first show.
    Component.onCompleted: root.playOpen()
}
