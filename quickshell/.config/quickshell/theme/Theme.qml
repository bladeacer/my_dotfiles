pragma Singleton
import QtQuick

QtObject {
    readonly property string fontMono: "Departure Mono Nerd Font Mono"

    property color bgNormal:    Qt.rgba(22/255, 24/255, 33/255, 1.0)
    property color bgHeader:    Qt.rgba(30/255, 33/255, 50/255, 1.0)
    property color bgAlt:       Qt.rgba(46/255, 50/255, 68/255, 1.0)
    property color fgNormal:    Qt.rgba(198/255, 200/255, 209/255, 1.0)
    property color fgMuted:     Qt.rgba(107/255, 112/255, 137/255, 1.0)
    property color accentBlue:  Qt.rgba(132/255, 160/255, 198/255, 1.0)
    readonly property color accentGreen: Qt.rgba(180/255, 190/255, 130/255, 1.0)
    readonly property color accentRed:   Qt.rgba(226/255, 120/255, 120/255, 1.0)
    readonly property color accentOrange:Qt.rgba(226/255, 164/255, 120/255, 1.0)
    readonly property color accentPurple:Qt.rgba(119/255, 89/255, 180/255, 1.0)
    readonly property color accentPink:  Qt.rgba(190/255, 130/255, 160/255, 1.0)
    property color selectionBg: Qt.rgba(69/255, 75/255, 104/255, 1.0)
    property color widgetBg:    Qt.rgba(30/255, 33/255, 50/255, 0.92)
    property color borderMain:  Qt.rgba(132/255, 160/255, 198/255, 0.18)

    property color accentBlueDim:   Qt.rgba(accentBlue.r, accentBlue.g, accentBlue.b, 0.1)
    property color borderSubdued:   Qt.rgba(borderMain.r, borderMain.g, borderMain.b, 0.3)
    property color accentRedDim:    Qt.rgba(accentRed.r, accentRed.g, accentRed.b, 0.15)
    property color accentBlueGhost: Qt.rgba(accentBlue.r, accentBlue.g, accentBlue.b, 0.08)
    property color fgGhost:         Qt.rgba(1, 1, 1, 0.05)

    readonly property int borderThin: 1
    readonly property int barHeight: 28
    readonly property int padding: 12
    readonly property int textSm: 11
    readonly property int textMd: 11
    readonly property int textLg: 11
    readonly property int animDur: 140

    // Animation duration tokens (no magic numbers per widget).
    readonly property int openDur: 350
    readonly property int closeDur: 250

    // Corner radius and elevation shadow tokens.
    readonly property int radius: 6
    readonly property int radiusLg: 10
    readonly property color elevationShadowColor: Qt.rgba(0, 0, 0, 1.0)
    readonly property int elevationBlur: 20
    readonly property int elevationOffsetY: 4

    // Surface roles, derived from the Iceberg Dark palette. Recomputed by
    // applyKdeColors when KDE theme colors change.
    property color surface:                bgNormal
    property color surfaceVariant:         bgAlt
    property color surfaceContainer:       bgHeader
    property color surfaceContainerHigh:   selectionBg
    property color onSurface:              fgNormal
    property color onSurfaceVariant:       fgMuted

    // Elevation levels: blurPx / offsetY / alpha, modeled on
    // DankMaterialShell's Theme tokens.
    readonly property var elevationLevel1: ({ blurPx: 8,  offsetY: 2, alpha: 0.20 })
    readonly property var elevationLevel2: ({ blurPx: 14, offsetY: 4, alpha: 0.28 })
    readonly property var elevationLevel3: ({ blurPx: 22, offsetY: 7, alpha: 0.36 })
    readonly property var elevationLevel4: ({ blurPx: 32, offsetY: 10, alpha: 0.44 })

    function applyKdeColors(jsonString) {
        function parseColor(v) {
            if (!v) return null
            var parts = v.split(",")
            if (parts.length !== 3) return null
            var r = parseInt(parts[0])
            var g = parseInt(parts[1])
            var b = parseInt(parts[2])
            if (isNaN(r) || isNaN(g) || isNaN(b)) return null
            return Qt.rgba(r/255, g/255, b/255, 1.0)
        }

        try {
            var data = JSON.parse(jsonString.trim())
        } catch (e) {
            print("[Theme] Failed to parse kdeglobals JSON:", e)
            return
        }

        if (data["Colors:Window"]) {
            var w = data["Colors:Window"]
            var bg = parseColor(w.BackgroundNormal)
            if (bg) { bgNormal = bg; bgHeader = bg; }
            var fg = parseColor(w.ForegroundNormal)
            if (fg) fgNormal = fg
            var muted = parseColor(w.ForegroundInactive)
            if (muted) fgMuted = muted
            var alt = parseColor(w.BackgroundAlternate)
            if (alt) bgAlt = alt
            var accent = parseColor(w.DecorationFocus)
            if (accent) accentBlue = accent
        }
        if (data["Colors:Selection"]) {
            var s = data["Colors:Selection"]
            var sel = parseColor(s.BackgroundNormal)
            if (sel) selectionBg = sel
        }

        widgetBg = Qt.rgba(bgNormal.r, bgNormal.g, bgNormal.b, 0.92)
        borderMain = Qt.rgba(accentBlue.r, accentBlue.g, accentBlue.b, 0.18)

        accentBlueDim   = Qt.rgba(accentBlue.r, accentBlue.g, accentBlue.b, 0.1)
        borderSubdued   = Qt.rgba(borderMain.r, borderMain.g, borderMain.b, 0.3)
        accentRedDim    = Qt.rgba(accentRed.r, accentRed.g, accentRed.b, 0.15)
        accentBlueGhost = Qt.rgba(accentBlue.r, accentBlue.g, accentBlue.b, 0.08)
        fgGhost         = Qt.rgba(1, 1, 1, 0.05)

        // Recompute derived surface roles on re-application.
        surface              = bgNormal
        surfaceVariant       = bgAlt
        surfaceContainer     = bgHeader
        surfaceContainerHigh = selectionBg
        onSurface            = fgNormal
        onSurfaceVariant     = fgMuted
    }

    function blockMeter(val) {
        if (val > 75) return "\u2582\u2584\u2586\u2588"
        if (val > 50) return "\u2582\u2584\u2586\u2591"
        if (val > 25) return "\u2582\u2584\u2591\u2591"
        if (val > 0)  return "\u2582\u2591\u2591\u2591"
        return "\u2591\u2591\u2591\u2591"
    }

    function frameHeader(label, width) {
        var inner = "\u2500\u2500 [ " + label + " ]"
        width = width || 42
        var pad = width - inner.length
        if (pad < 0) pad = 0
        return "\u250c" + inner + "\u2500".repeat(pad) + "\u2510"
    }

    function frameFooter(width) {
        width = width || 42
        return "\u2514" + "\u2500".repeat(width) + "\u2518"
    }
}
