// Adaptive: the login twin of the adaptive rice. The current wallpaper and Caelestia's Material You
// colours taken from it, copied to /var/lib/login-rice/.adaptive by the login-rice-adaptive user
// service (nixos/modules/desktop/default.nix): the greeter can't read the home folder.
// The wallpaper drifts and follows the mouse, a Material "cookie" turns behind the avatar (faster
// while typing), the password characters are Material shapes, and on login the card fades while
// the wallpaper comes back into focus behind a ripple, like opening onto the desktop.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects

Rectangle {
    id: root

    width: 1920
    height: 1080
    color: background

    readonly property real u: Math.min(width / 1920, height / 1080) // 1 at 1080p, 2 at 4K
    readonly property string fontName: config.AdaptiveFont || "Rubik"
    readonly property string dataDir: "file:///var/lib/login-rice/.adaptive/"

    // ---------- colours: Caelestia's scheme, or a soft violet one before the first sync ----------
    Loader {
        id: schemeFile
        source: root.dataDir + "Scheme.qml"
    }
    readonly property var pal: schemeFile.item ? schemeFile.item.scheme.colours : ({})
    readonly property bool light: schemeFile.item ? schemeFile.item.scheme.mode === "light" : false
    function c(key, fallback) { const v = pal[key]; return v ? "#" + v : fallback; }

    readonly property color background: c("background", "#141318")
    readonly property color surfaceContainer: c("surfaceContainer", "#201F25")
    readonly property color surfaceHighest: c("surfaceContainerHighest", "#35343A")
    readonly property color inkSurface: c("onSurface", "#E5E1E9")
    readonly property color inkSurfaceVariant: c("onSurfaceVariant", "#C9C5D0")
    readonly property color outline: c("outline", "#938F99")
    readonly property color outlineVariant: c("outlineVariant", "#48454E")
    readonly property color primary: c("primary", "#CBC4FF")
    readonly property color inkPrimary: c("onPrimary", "#322A6B")
    readonly property color primaryContainer: c("primaryContainer", "#494283")
    readonly property color inkPrimaryContainer: c("onPrimaryContainer", "#E6DEFF")
    readonly property color secondary: c("secondary", "#C9C3DC")
    readonly property color secondaryContainer: c("secondaryContainer", "#48455A")
    readonly property color inkSecondaryContainer: c("onSecondaryContainer", "#E5DFF9")
    readonly property color tertiary: c("tertiary", "#EDB8CD")
    readonly property color tertiaryContainer: c("tertiaryContainer", "#653B4D")
    readonly property color errorColour: c("error", "#FFB4AB")

    // ---------- state ----------
    property int userIndex: 0
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property bool busy: false
    property real blur: busy ? 0 : (pw.text.length > 0 ? 1 : 0.55)
    Behavior on blur { NumberAnimation { duration: 900; easing.type: Easing.InOutCubic } }

    readonly property var shapes: ["cookie", "circle", "clover", "square", "flower", "triangle", "pentagon", "sunny"]

    function userAt(i) { const it = users.itemAt(i); return it ? it.name : ""; }
    function userLabel(i) { const it = users.itemAt(i); return it ? (it.realName || it.name) : ""; }
    function userIcon(i) { const it = users.itemAt(i); return it ? it.icon : ""; }
    function sessionLabel(i) { const it = sessions.itemAt(i); return it ? it.name : ""; }

    function login() {
        if (busy) return;
        busy = true;
        message.text = "";
        const p = field.mapToItem(root, field.width / 2, field.height / 2);
        ripple.cx = p.x;
        ripple.cy = p.y;
        rippleIn.restart();
        // Authenticate once the card is gone: a successful login tears the greeter down at once
        authDelay.restart();
    }
    function failed() {
        busy = false;
        pw.text = "";
        rippleIn.stop();
        rippleOut.restart();
        message.text = config.AdaptiveLoginFailed || "Wrong password";
        shake.restart();
        pw.forceActiveFocus();
    }

    Timer {
        id: authDelay
        interval: 750
        onTriggered: sddm.login(root.userAt(root.userIndex), pw.text, root.sessionIndex)
    }
    Connections {
        target: sddm
        function onLoginFailed() { root.failed(); }
    }

    // Hidden lookups into the models (role values are only reachable from delegates)
    Repeater {
        id: users
        model: userModel
        delegate: Item {
            required property string name
            required property string realName
            required property string icon
            required property int index
            Component.onCompleted: if (name === userModel.lastUser) root.userIndex = index
        }
    }
    Repeater {
        id: sessions
        model: sessionModel
        delegate: Item { required property string name }
    }

    // ---------- wallpaper: slow drift, mouse parallax, blur while the card is up ----------
    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        property real px: containsMouse ? mouseX / width - 0.5 : 0
        property real py: containsMouse ? mouseY / height - 0.5 : 0
        Behavior on px { SmoothedAnimation { velocity: 0.35 } }
        Behavior on py { SmoothedAnimation { velocity: 0.35 } }
    }

    Item {
        id: wallLayer
        anchors.fill: parent

        Image {
            id: wall
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: -pointer.px * 40 * root.u
            anchors.verticalCenterOffset: -pointer.py * 26 * root.u
            width: parent.width * 1.08
            height: parent.height * 1.08
            source: root.dataDir + "wallpaper.jpg"
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            visible: false
            SequentialAnimation on scale {
                loops: Animation.Infinite
                NumberAnimation { from: 1; to: 1.05; duration: 40000; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1.05; to: 1; duration: 40000; easing.type: Easing.InOutSine }
            }
        }
        MultiEffect {
            anchors.fill: wall
            scale: wall.scale
            source: wall
            visible: wall.status === Image.Ready
            autoPaddingEnabled: false
            blurEnabled: true
            blurMax: 64
            blur: root.blur
            saturation: 0.1 * root.blur
            brightness: (root.light ? 0.06 : -0.08) * root.blur
        }

        // No wallpaper synced yet: soft blobs of the scheme's colours
        Repeater {
            model: wall.status === Image.Ready ? 0 : 3
            Rectangle {
                required property int index
                readonly property real s: [0.9, 0.7, 0.6][index] * root.height
                width: s
                height: s
                radius: s / 2
                x: [0.05, 0.55, 0.3][index] * root.width - pointer.px * 30 * (index + 1)
                y: [0.0, 0.35, 0.55][index] * root.height - pointer.py * 20 * (index + 1)
                color: [root.primaryContainer, root.tertiaryContainer, root.secondaryContainer][index]
                opacity: 0.55
                layer.enabled: true
                layer.effect: MultiEffect { blurEnabled: true; blurMax: 64; blur: 1 }
            }
        }
    }

    Rectangle { // scrim with the scheme's background, lighter as the desktop comes back
        anchors.fill: parent
        color: root.background
        opacity: 0.12 + 0.28 * root.blur
    }

    // ---------- the ripple of the login ----------
    Rectangle {
        id: ripple
        property real cx: root.width / 2
        property real cy: root.height / 2
        property real r: 0
        x: cx - r
        y: cy - r
        width: r * 2
        height: r * 2
        radius: r
        color: root.primary
        opacity: 0
    }
    ParallelAnimation {
        id: rippleIn
        NumberAnimation { target: ripple; property: "r"; from: 0; to: Math.hypot(root.width, root.height); duration: 1100; easing.type: Easing.OutCubic }
        SequentialAnimation {
            NumberAnimation { target: ripple; property: "opacity"; from: 0.35; to: 0.35; duration: 200 }
            NumberAnimation { target: ripple; property: "opacity"; to: 0; duration: 900; easing.type: Easing.InQuad }
        }
        NumberAnimation { target: stack; property: "opacity"; to: 0; duration: 450; easing.type: Easing.OutCubic }
        NumberAnimation { target: stack; property: "scale"; to: 0.94; duration: 450; easing.type: Easing.OutCubic }
        NumberAnimation { target: chrome; property: "opacity"; to: 0; duration: 450 }
    }
    ParallelAnimation {
        id: rippleOut
        NumberAnimation { target: ripple; property: "opacity"; to: 0; duration: 200 }
        NumberAnimation { target: stack; property: "opacity"; to: 1; duration: 500; easing.type: Easing.OutCubic }
        NumberAnimation { target: stack; property: "scale"; to: 1; duration: 500; easing.type: Easing.OutBack }
        NumberAnimation { target: chrome; property: "opacity"; to: 1; duration: 500 }
    }

    // ---------- clock + card ----------
    Column {
        id: stack
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -10 * root.u
        spacing: 28 * root.u
        transformOrigin: Item.Center

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 0
            Text {
                id: clock
                anchors.horizontalCenter: parent.horizontalCenter
                font.family: root.fontName
                font.pixelSize: 132 * root.u
                font.weight: Font.DemiBold
                color: root.primary
                text: Qt.formatTime(new Date(), "HH:mm")
            }
            Text {
                id: date
                anchors.horizontalCenter: parent.horizontalCenter
                font.family: root.fontName
                font.pixelSize: 26 * root.u
                color: root.inkSurfaceVariant
                text: Qt.formatDate(new Date(), "dddd d MMMM")
            }
            Timer {
                interval: 1000; running: true; repeat: true
                onTriggered: {
                    const now = new Date();
                    clock.text = Qt.formatTime(now, "HH:mm");
                    date.text = Qt.formatDate(now, "dddd d MMMM");
                }
            }
        }

        Rectangle {
            id: card
            anchors.horizontalCenter: parent.horizontalCenter
            width: 460 * root.u
            height: inner.height + 64 * root.u
            radius: 36 * root.u
            color: Qt.alpha(root.surfaceContainer, 0.82)
            border.width: 1
            border.color: Qt.alpha(root.outlineVariant, 0.6)
            transform: Translate { id: shakeX }

            Column {
                id: inner
                anchors.centerIn: parent
                width: parent.width - 64 * root.u
                spacing: 16 * root.u

                // avatar in a turning Material cookie
                Item {
                    id: avatarBox
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 156 * root.u
                    height: 156 * root.u

                    MaterialShape {
                        id: cookie
                        anchors.fill: parent
                        kind: "sunny"
                        colour: pw.activeFocus ? root.primary : root.primaryContainer
                        property real speed: root.busy ? 8 : 1 + Math.min(pw.text.length, 12) * 0.5
                        Behavior on colour { ColorAnimation { duration: 300 } }
                        Behavior on speed { NumberAnimation { duration: 500 } }
                        Timer { // a step per frame, so the speed can change smoothly
                            interval: 16; running: true; repeat: true
                            onTriggered: cookie.rotation = (cookie.rotation + cookie.speed * 0.12) % 360
                        }
                    }
                    Rectangle {
                        id: avatarBg
                        anchors.centerIn: parent
                        width: parent.width * 0.8
                        height: width
                        radius: width / 2
                        color: root.secondaryContainer

                        Text { // initial, when there is no avatar picture (or only SDDM's default face)
                            anchors.centerIn: parent
                            visible: !avatar.real
                            font.family: root.fontName
                            font.pixelSize: 58 * root.u
                            font.weight: Font.Medium
                            color: root.inkSecondaryContainer
                            text: (users.count, root.userLabel(root.userIndex).charAt(0).toUpperCase())
                        }
                        Image {
                            id: avatar
                            readonly property bool real: status === Image.Ready && !String(source).includes("/sddm/faces/")
                            anchors.fill: parent
                            source: (users.count, root.userIcon(root.userIndex))
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            visible: false
                        }
                        Rectangle {
                            id: avatarMask
                            anchors.fill: avatar
                            radius: width / 2
                            layer.enabled: true
                            visible: false
                        }
                        MultiEffect {
                            anchors.fill: avatar
                            visible: avatar.real
                            source: avatar
                            maskEnabled: true
                            maskSource: avatarMask
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 1
                        }
                    }
                }

                Text { // user, click to cycle
                    anchors.horizontalCenter: parent.horizontalCenter
                    font.family: root.fontName
                    font.pixelSize: 28 * root.u
                    font.weight: Font.Medium
                    color: userMouse.containsMouse ? root.primary : root.inkSurface
                    Behavior on color { ColorAnimation { duration: 200 } }
                    text: (users.count, users.count > 1 ? "‹  " : "") + root.userLabel(root.userIndex) + (users.count > 1 ? "  ›" : "")
                    MouseArea {
                        id: userMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.userIndex = (root.userIndex + 1) % users.count
                    }
                }

                // password field, its characters drawn as Material shapes
                Item {
                    id: field
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    height: 60 * root.u

                    Rectangle {
                        id: frame
                        anchors.fill: parent
                        radius: height / 2
                        color: root.surfaceHighest
                        border.width: 2 * root.u
                        border.color: pw.activeFocus ? root.primary : "transparent"
                        Behavior on border.color { ColorAnimation { duration: 250 } }
                    }

                    TextField {
                        id: pw
                        anchors.fill: parent
                        anchors.leftMargin: 24 * root.u
                        anchors.rightMargin: 64 * root.u
                        background: null
                        echoMode: TextInput.Password
                        color: "transparent" // the shapes below show the characters
                        selectionColor: "transparent"
                        selectedTextColor: "transparent"
                        cursorDelegate: Item {}
                        font.pixelSize: 20 * root.u
                        enabled: !root.busy
                        focus: true
                        onAccepted: root.login()
                        Keys.onEscapePressed: text = ""
                    }
                    Row {
                        id: shapeRow
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 24 * root.u
                        spacing: 6 * root.u
                        readonly property int fits: Math.max(0, Math.floor((field.width - 88 * root.u) / (26 * root.u)))

                        // A ListModel, not `model: pw.text.length`: only the changed shape moves.
                        // `n` is the character's position, so shapes don't change as the oldest scroll out.
                        ListModel { id: dots }
                        function sync() {
                            const len = pw.text.length;
                            const shown = Math.min(len, fits);
                            while (dots.count > 0 && dots.get(dots.count - 1).n >= len)
                                dots.remove(dots.count - 1);
                            let next = dots.count > 0 ? dots.get(dots.count - 1).n + 1 : len - shown;
                            for (; next < len; next++)
                                dots.append({ n: next });
                            while (dots.count > shown)
                                dots.remove(0);
                            while (dots.count < shown)
                                dots.insert(0, { n: dots.get(0).n - 1 });
                        }
                        Connections {
                            target: pw
                            function onTextChanged() { shapeRow.sync() }
                        }
                        onFitsChanged: sync()

                        Repeater {
                            model: dots
                            MaterialShape {
                                required property int n
                                width: 20 * root.u
                                height: 20 * root.u
                                kind: root.shapes[n % root.shapes.length]
                                colour: [root.primary, root.secondary, root.tertiary][n % 3]
                                rotation: n * 17
                                scale: 0
                                Component.onCompleted: scale = 1
                                Behavior on scale { SpringAnimation { spring: 4; damping: 0.28; epsilon: 0.005 } }
                            }
                        }
                    }
                    Text { // own placeholder: the Controls one hides while focused
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 26 * root.u
                        visible: pw.text.length === 0
                        font.family: root.fontName
                        font.pixelSize: 19 * root.u
                        color: root.inkSurfaceVariant
                        text: config.AdaptivePlaceholder || "Password"
                    }

                    // go button: a filled Material shape with an arrow
                    Item {
                        id: go
                        anchors.right: parent.right
                        anchors.rightMargin: 8 * root.u
                        anchors.verticalCenter: parent.verticalCenter
                        width: 44 * root.u
                        height: 44 * root.u
                        opacity: pw.text.length > 0 ? 1 : 0.35
                        scale: goMouse.pressed ? 0.88 : (goMouse.containsMouse && pw.text.length > 0 ? 1.08 : 1)
                        Behavior on opacity { NumberAnimation { duration: 200 } }
                        Behavior on scale { SpringAnimation { spring: 5; damping: 0.3 } }
                        MaterialShape {
                            anchors.fill: parent
                            kind: pw.text.length > 0 ? "cookie" : "circle"
                            colour: root.primary
                            rotation: cookie.rotation * 0.5
                        }
                        Canvas { // arrow
                            anchors.centerIn: parent
                            width: 18 * root.u
                            height: 18 * root.u
                            property color ink: root.inkPrimary
                            onInkChanged: requestPaint()
                            onPaint: {
                                const ctx = getContext("2d");
                                ctx.reset();
                                ctx.strokeStyle = ink;
                                ctx.lineWidth = 2.4 * root.u;
                                ctx.lineCap = "round";
                                ctx.lineJoin = "round";
                                ctx.beginPath();
                                ctx.moveTo(width * 0.12, height / 2);
                                ctx.lineTo(width * 0.88, height / 2);
                                ctx.moveTo(width * 0.55, height * 0.18);
                                ctx.lineTo(width * 0.88, height / 2);
                                ctx.lineTo(width * 0.55, height * 0.82);
                                ctx.stroke();
                            }
                        }
                        MouseArea {
                            id: goMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (pw.text.length > 0) root.login()
                        }
                    }
                }

                Text {
                    id: message
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 22 * root.u
                    font.family: root.fontName
                    font.pixelSize: 18 * root.u
                    color: root.errorColour
                    text: keyboard.capsLock ? "Caps Lock is on" : ""
                }
            }

            SequentialAnimation {
                id: shake
                ColorAnimation { target: frame; property: "border.color"; to: root.errorColour; duration: 1 }
                NumberAnimation { target: shakeX; property: "x"; to: -16 * root.u; duration: 50 }
                NumberAnimation { target: shakeX; property: "x"; to: 14 * root.u; duration: 70 }
                NumberAnimation { target: shakeX; property: "x"; to: -10 * root.u; duration: 70 }
                NumberAnimation { target: shakeX; property: "x"; to: 6 * root.u; duration: 70 }
                NumberAnimation { target: shakeX; property: "x"; to: 0; duration: 60 }
                PauseAnimation { duration: 700 }
                ScriptAction { script: frame.border.color = Qt.binding(() => pw.activeFocus ? root.primary : "transparent") }
            }
        }
    }

    // ---------- corners: host + palette at the top, session + power at the bottom ----------
    Item {
        id: chrome
        anchors.fill: parent
        anchors.margins: 32 * root.u

        Text {
            anchors.left: parent.left
            anchors.top: parent.top
            font.family: root.fontName
            font.pixelSize: 18 * root.u
            font.weight: Font.Medium
            color: root.inkSurfaceVariant
            text: sddm.hostName
        }

        Row { // the palette the wallpaper gave: what "adaptive" means
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: -8 * root.u
            Repeater {
                model: [root.primary, root.secondary, root.tertiary]
                Rectangle {
                    required property color modelData
                    width: 22 * root.u
                    height: width
                    radius: width / 2
                    color: modelData
                    border.width: 2 * root.u
                    border.color: root.background
                }
            }
        }

        Chip { // session, click to cycle
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            label: "◆  " + (sessions.count, root.sessionLabel(root.sessionIndex))
            onClicked: root.sessionIndex = (root.sessionIndex + 1) % sessions.count
        }

        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 10 * root.u
            Chip { visible: sddm.canSuspend; label: "Sleep"; onClicked: sddm.suspend() }
            Chip { visible: sddm.canReboot; label: "Restart"; onClicked: sddm.reboot() }
            Chip { visible: sddm.canPowerOff; label: "Power off"; onClicked: sddm.powerOff() }
        }
    }

    component Chip: Rectangle {
        id: chip
        property string label
        property bool tonal: false
        signal clicked
        height: 44 * root.u
        width: chipText.implicitWidth + 40 * root.u
        radius: height / 2
        color: chipMouse.containsMouse ? root.secondaryContainer : Qt.alpha(root.surfaceContainer, 0.8)
        Behavior on color { ColorAnimation { duration: 180 } }
        Text {
            id: chipText
            anchors.centerIn: parent
            font.family: root.fontName
            font.pixelSize: 17 * root.u
            font.weight: Font.Medium
            color: chipMouse.containsMouse ? root.inkSecondaryContainer : root.inkSurfaceVariant
            text: chip.label
        }
        MouseArea {
            id: chipMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    Component.onCompleted: pw.forceActiveFocus()
}
