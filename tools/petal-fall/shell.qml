// petal-fall: a gust of cherry petals falling across every screen, the transition of the petals
// rice: set_rice() (config/caelestia/hypr/rices.lua) plays it while the colours and the wallpaper
// change. A click-through overlay layer: it never takes the keyboard or the mouse, and quits by itself.
// Try it: petal-fall
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

ShellRoot {
    id: root

    // How long the fall lasts (ms): petals start over the first `spread`, each falling in `fall`
    readonly property int spread: 1800
    readonly property int fallMin: 2400
    readonly property int fallMax: 4000
    readonly property int lifetime: spread + fallMax + 200

    // The petals scheme's pinks (config/caelestia/schemes/petals): each petal gets one pair,
    // a pale base fading into its tip colour
    readonly property var palette: [
        { base: "#fff3f8", tip: "#ffa8cf" },
        { base: "#ffe4ef", tip: "#e88ab4" },
        { base: "#fffafc", tip: "#ffd9e8" },
        { base: "#fbe6f6", tip: "#d49ac8" },
        { base: "#fff0f5", tip: "#f7b6d2" }
    ]

    // A cherry petal pointing up in a 100 × 100 box: narrow base at the bottom, notch at the tip
    readonly property string petalPath:
        "M 50 97 C 30 88 9 64 10 38 C 11 17 28 5 41 8 L 50 21 L 59 8 C 72 5 89 17 90 38 C 91 64 70 88 50 97 Z"

    Timer {
        running: true
        interval: root.lifetime
        onTriggered: Qt.quit()
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "petal-fall"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {} // empty input region: clicks go through to the windows below

            // Wider screens get more petals; one gust blows them all the same way
            readonly property int count: Math.round(Math.max(60, Math.min(180, width / 12)))
            readonly property real wind: (Math.random() < 0.5 ? -1 : 1) * height * (0.35 + Math.random() * 0.25)

            Repeater {
                model: win.count

                Item {
                    id: petal

                    // depth 0 = far (small, faint, slow), 1 = near (big, bright, fast)
                    readonly property real depth: Math.pow(Math.random(), 1.8)
                    readonly property real size: 18 + depth * 56
                    readonly property var colours: root.palette[Math.floor(Math.random() * root.palette.length)]
                    readonly property int delay: Math.round(Math.pow(Math.random(), 0.9) * root.spread)
                    readonly property int fall: root.fallMax - depth * (root.fallMax - root.fallMin) + Math.random() * 400
                    // Near petals feel the gust more; start wide enough that the screen is covered all along
                    readonly property real drift: win.wind * (0.6 + depth * 0.6) * (0.8 + Math.random() * 0.4)
                    readonly property real startX: Math.min(0, -drift) + Math.random() * (win.width + Math.abs(drift))
                    // The sway of a falling leaf, a spin, and a tumble (flipping over, seen edge-on)
                    readonly property real swayAmp: 15 + Math.random() * 45
                    readonly property real sways: 1 + Math.random() * 2
                    readonly property real phase: Math.random() * Math.PI * 2
                    readonly property real spin0: Math.random() * 360
                    readonly property real spin: (Math.random() - 0.5) * 540
                    readonly property real tumbles: 0.6 + Math.random() * 2.2

                    property real t: 0 // 0 → 1 along the fall

                    readonly property real flip: Math.cos(phase + t * tumbles * 2 * Math.PI)

                    width: size
                    height: size
                    z: depth
                    // fade in at the top and out near the bottom, a little darker on the back side
                    opacity: t <= 0 ? 0 : (0.5 + depth * 0.5) * Math.min(1, t * 12) * Math.min(1, (1 - t) * 8)
                    x: startX + drift * (t + 0.25 * t * t) / 1.25 + swayAmp * Math.sin(phase + t * sways * 2 * Math.PI) - size / 2
                    y: -size + (win.height + 2 * size) * t

                    NumberAnimation on t {
                        id: falling
                        from: 0; to: 1
                        duration: petal.fall
                        running: false // started after the delay below
                    }
                    SequentialAnimation {
                        running: true
                        PauseAnimation { duration: petal.delay }
                        ScriptAction { script: falling.start() }
                    }

                    // drawn in the petal's own 100 × 100 box, scaled to its size as a whole (gradient too)
                    Shape {
                        width: 100
                        height: 100
                        anchors.centerIn: parent
                        scale: petal.size / 100
                        preferredRendererType: Shape.CurveRenderer
                        transform: [
                            Scale {
                                origin.x: 50
                                origin.y: 50
                                // never fully 0: an edge-on petal still shows as a sliver
                                xScale: Math.sign(petal.flip || 1) * Math.max(0.08, Math.abs(petal.flip))
                            },
                            Rotation {
                                origin.x: 50
                                origin.y: 50
                                angle: petal.spin0 + petal.spin * petal.t
                            }
                        ]

                        ShapePath {
                            strokeColor: "transparent"
                            fillGradient: LinearGradient {
                                x1: 50; y1: 97
                                x2: 50; y2: 8
                                GradientStop { position: 0.0; color: petal.colours.base }
                                GradientStop { position: 1.0; color: Qt.darker(petal.colours.tip, petal.flip < 0 ? 1.18 : 1.0) }
                            }
                            PathSvg { path: root.petalPath }
                        }
                    }
                }
            }
        }
    }
}
