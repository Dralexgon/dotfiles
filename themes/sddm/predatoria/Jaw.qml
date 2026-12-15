// One jaw of the bite that closes over the greeter while logging in (Main.qml, "fangs").
// The upper jaw hangs its teeth and two long fangs downwards, the lower jaw points its teeth up,
// shifted by half a tooth so both rows interlock when the mouth is shut.
// Painted once (on resize only): Main.qml just slides the two canvases, nothing repaints per frame.
import QtQuick

Canvas {
    id: c

    property bool upper: true
    property real u: 1
    property real jawHeight: 600   // the dark part, from the screen edge to the gum line
    readonly property real tooth: 56 * u      // width of a tooth
    readonly property real toothLen: 80 * u   // the teeth just fill the gap between the gums when shut
    readonly property real fangLen: 190 * u
    readonly property real fangWidth: 104 * u
    readonly property real fangOffset: 0.15   // fangs at the centre ± this fraction of the width
    // y of the gum line inside the canvas
    readonly property real gum: upper ? jawHeight : toothLen

    height: upper ? jawHeight + fangLen + 12 * u : jawHeight + toothLen
    antialiasing: true
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    function fangXs() {
        return [width * (0.5 - fangOffset), width * (0.5 + fangOffset)];
    }

    // A slightly curved tooth from the gum line at y0, tip at y0 + len (len < 0 points up)
    function toothPath(ctx, x, hw, y0, len) {
        const root = y0 - Math.sign(len) * 8 * u; // starts under the jaw so no seam shows
        ctx.beginPath();
        ctx.moveTo(x - hw, root);
        ctx.lineTo(x - hw, y0);
        ctx.bezierCurveTo(x - hw, y0 + len * 0.55, x - hw * 0.2, y0 + len * 0.85, x, y0 + len);
        ctx.bezierCurveTo(x + hw * 0.2, y0 + len * 0.85, x + hw, y0 + len * 0.55, x + hw, y0);
        ctx.lineTo(x + hw, root);
        ctx.closePath();
    }

    function paintTooth(ctx, x, hw, len, bloody) {
        const y0 = gum;
        const g = ctx.createLinearGradient(0, y0, 0, y0 + len);
        g.addColorStop(0, "#8C7275");
        g.addColorStop(0.25, "#E6D8D9");
        if (bloody) {
            g.addColorStop(0.62, "#EFE3E4");
            g.addColorStop(0.85, "#D3203C");
            g.addColorStop(1, "#8A0012");
        } else {
            g.addColorStop(1, "#F6ECEC");
        }
        toothPath(ctx, x, hw, y0, len);
        ctx.fillStyle = g;
        ctx.fill();
        ctx.lineWidth = 2 * u;
        ctx.strokeStyle = "#2A0008";
        ctx.stroke();
        // a thin highlight down one side
        ctx.beginPath();
        ctx.moveTo(x - hw * 0.45, y0 + len * 0.15);
        ctx.quadraticCurveTo(x - hw * 0.4, y0 + len * 0.6, x - hw * 0.08, y0 + len * 0.88);
        ctx.lineWidth = 2.5 * u;
        ctx.strokeStyle = "rgba(255,255,255,0.35)";
        ctx.stroke();
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const dir = upper ? 1 : -1; // teeth point down from the upper jaw, up from the lower one
        const fangs = fangXs();
        const nearFang = (x, margin) => fangs.some(f => Math.abs(x - f) < margin);

        // regular teeth; the lower row is shifted by half a tooth and leaves room for the fangs
        const shift = upper ? tooth / 2 : 0;
        const count = Math.ceil(width / tooth) + 1;
        for (let i = 0; i < count; i++) {
            const x = i * tooth + shift;
            if (upper ? nearFang(x, fangWidth / 2) : nearFang(x, fangWidth / 2 + tooth * 0.4))
                continue;
            paintTooth(ctx, x, tooth * 0.42, dir * toothLen * (0.85 + 0.15 * Math.random()), false);
        }
        if (upper)
            for (const f of fangs)
                paintTooth(ctx, f, fangWidth / 2, fangLen, true);

        // the jaw itself, over the roots, with a raw red lip along the gum line
        const top = upper ? 0 : gum;
        const g = ctx.createLinearGradient(0, upper ? 0 : height, 0, gum);
        g.addColorStop(0, "#000000");
        g.addColorStop(0.8, "#0A0002");
        g.addColorStop(0.95, "#3A0510");
        g.addColorStop(1, "#8A0012");
        ctx.fillStyle = g;
        ctx.fillRect(0, top, width, jawHeight);
        // gum scallops between the teeth
        ctx.fillStyle = "#5C0A14";
        for (let i = 0; i < count; i++) {
            const x = i * tooth + shift;
            if (nearFang(x, fangWidth / 2))
                continue;
            ctx.beginPath();
            ctx.ellipse(x - tooth * 0.42, gum - 7 * u, tooth * 0.84, 14 * u);
            ctx.fill();
        }
        for (const f of upper ? fangs : []) {
            ctx.beginPath();
            ctx.ellipse(f - fangWidth * 0.55, gum - 9 * u, fangWidth * 1.1, 18 * u);
            ctx.fill();
        }
        // crimson rim
        ctx.fillStyle = "#D3203C";
        ctx.fillRect(0, upper ? gum - 3 * u : gum, width, 3 * u);
    }
}
