// A Material You shape (the rounded "expressive" shapes of Android's Material 3), drawn as a polar
// curve: r(θ) = 1 + bump·cos(lobes·θ). lobes 0 is a circle; "square" is a superellipse instead.
import QtQuick

Canvas {
    id: root

    property color colour: "#CBC4FF"
    property string kind: "cookie" // circle, cookie, clover, flower, triangle, square, pentagon

    readonly property var kinds: ({
        circle: { lobes: 0, bump: 0 },
        cookie: { lobes: 9, bump: 0.07 },
        clover: { lobes: 4, bump: 0.22 },
        flower: { lobes: 6, bump: 0.13 },
        triangle: { lobes: 3, bump: 0.14 },
        pentagon: { lobes: 5, bump: 0.09 },
        sunny: { lobes: 12, bump: 0.05 }
    })

    implicitWidth: 22
    implicitHeight: 22
    antialiasing: true

    onColourChanged: requestPaint()
    onKindChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const cx = width / 2, cy = height / 2;
        const steps = 120;
        ctx.beginPath();
        if (kind === "square") {
            const r = Math.min(width, height) / 2 * 0.92, p = 4.5; // superellipse
            for (let i = 0; i <= steps; i++) {
                const t = i / steps * Math.PI * 2;
                const c = Math.cos(t), s = Math.sin(t);
                const x = cx + r * Math.sign(c) * Math.pow(Math.abs(c), 2 / p);
                const y = cy + r * Math.sign(s) * Math.pow(Math.abs(s), 2 / p);
                i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y);
            }
        } else {
            const k = kinds[kind] || kinds.circle;
            const r = Math.min(width, height) / 2 / (1 + k.bump);
            for (let i = 0; i <= steps; i++) {
                const t = i / steps * Math.PI * 2 - Math.PI / 2;
                const rr = r * (1 + k.bump * Math.cos(k.lobes * (t + Math.PI / 2)));
                const x = cx + rr * Math.cos(t), y = cy + rr * Math.sin(t);
                i === 0 ? ctx.moveTo(x, y) : ctx.lineTo(x, y);
            }
        }
        ctx.closePath();
        ctx.fillStyle = colour;
        ctx.fill();
    }
}
