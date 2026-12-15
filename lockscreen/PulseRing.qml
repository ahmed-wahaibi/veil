/*
    veil: pulse ring password indicator.

    A ring around the user's avatar. Each typed character makes the ring beat and sends a
    ripple outward; while there is text the ring breathes. Backspace makes it contract.
    failed() flashes it red, succeeded() sends a burst in the success colour.

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: ring

    property real diameter: Kirigami.Units.gridUnit * 8
    property int length: 0
    property color baseColor: Kirigami.Theme.highlightColor

    property bool _failed: false
    property bool _succeeded: false
    property int _previousLength: 0

    readonly property color currentColor: _failed ? Kirigami.Theme.negativeTextColor
                                        : _succeeded ? Kirigami.Theme.positiveTextColor
                                        : baseColor

    width: diameter
    height: diameter

    function failed() {
        _succeeded = false;
        _failed = true;
        failTimer.restart();
        ripple(1.5, 900);
    }

    function succeeded() {
        _failed = false;
        _succeeded = true;
        ripple(2.6, 450);
        ripple(1.8, 350);
    }

    function ripple(maxScale, duration) {
        rippleComponent.createObject(ring, { maxScale: maxScale, duration: duration });
    }

    onLengthChanged: {
        if (length > _previousLength) {
            beat.restart();
            ripple(1.7, 750);
        } else if (length < _previousLength) {
            contract.restart();
        }
        _previousLength = length;
    }

    Timer {
        id: failTimer
        interval: 900
        onTriggered: ring._failed = false
    }

    // Soft outer glow; breathes while there is text in the password field.
    Rectangle {
        id: glow
        anchors.centerIn: parent
        width: ring.diameter + Kirigami.Units.largeSpacing
        height: width
        radius: width / 2
        color: "transparent"
        border.width: Kirigami.Units.smallSpacing * 2
        border.color: ring.currentColor
        opacity: 0
        scale: core.scale

        SequentialAnimation on opacity {
            running: ring.length > 0 || ring._failed
            loops: Animation.Infinite
            alwaysRunToEnd: true
            NumberAnimation { to: 0.35; duration: 900; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0.08; duration: 900; easing.type: Easing.InOutSine }
        }
    }

    // The ring itself.
    Rectangle {
        id: core
        anchors.centerIn: parent
        width: ring.diameter
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 3
        border.color: ring.currentColor
        opacity: ring.length > 0 || ring._failed || ring._succeeded ? 1 : 0.4

        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
        Behavior on border.color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }

    SequentialAnimation {
        id: beat
        NumberAnimation { target: core; property: "scale"; to: 1.07; duration: 70; easing.type: Easing.OutQuad }
        NumberAnimation { target: core; property: "scale"; to: 1.0; duration: 260; easing.type: Easing.OutBack }
    }

    SequentialAnimation {
        id: contract
        NumberAnimation { target: core; property: "scale"; to: 0.95; duration: 70; easing.type: Easing.OutQuad }
        NumberAnimation { target: core; property: "scale"; to: 1.0; duration: 200; easing.type: Easing.OutQuad }
    }

    Component {
        id: rippleComponent

        Rectangle {
            id: rippleItem
            property real maxScale: 1.7
            property int duration: 750

            anchors.centerIn: parent
            width: ring.diameter
            height: width
            radius: width / 2
            color: "transparent"
            border.width: 2
            border.color: ring.currentColor
            opacity: 0.8

            ParallelAnimation {
                running: true
                NumberAnimation { target: rippleItem; property: "scale"; from: 1.0; to: rippleItem.maxScale; duration: rippleItem.duration; easing.type: Easing.OutCubic }
                NumberAnimation { target: rippleItem; property: "opacity"; from: 0.8; to: 0; duration: rippleItem.duration; easing.type: Easing.OutQuad }
                onFinished: rippleItem.destroy()
            }
        }
    }
}
