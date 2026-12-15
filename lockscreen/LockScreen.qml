/*
    SPDX-FileCopyrightText: 2014 Aleix Pol Gonzalez <aleixpol@blue-systems.com>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick

Item {
    id: root
    property bool debug: false
    property string notification
    signal clearPassword()
    signal notificationRepeated()

    // These are magical properties that kscreenlocker looks for
    property bool viewVisible: false
    property bool suspendToRamSupported: false
    property bool suspendToDiskSupported: false

    // These are magical signals that kscreenlocker looks for
    signal suspendToDisk()
    signal suspendToRam()

    LayoutMirroring.enabled: Application.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    implicitWidth: 800
    implicitHeight: 600

    // veil: make the greeter window transparent and hide the wallpaper, so KWin's
    // live blur of the desktop shows through.
    readonly property var veilWindow: Window.window
    onVeilWindowChanged: {
        if (veilWindow) {
            veilWindow.color = "transparent";
        }
    }
    Binding {
        target: typeof wallpaper !== "undefined" ? wallpaper : null
        property: "visible"
        value: false
        when: target !== null
    }

    LockScreenUi {
        anchors.fill: parent
    }
}
