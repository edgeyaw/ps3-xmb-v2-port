// The wallpaper itself, without Plasma bits, so it can also be previewed with the `qml` tool.
import QtQuick
import QtQuick.Particles

Item {
    id: root
    // --- settings -------------------------------------------------------------------------
    property real month: 4            // PS3 background colour, 1-12 (4 = April, pink)
    property real night: 0.0          // 0 = day colours, 1 = night colours
    property color waveColor: "white"
    property bool running: true
    property real time: 0             // seconds; the wave and the sparkles share it
    // --------------------------------------------------------------------------------------
    readonly property real freqC: 0.1     // "Wave freq" in the original scene
    readonly property real freqT: 0.236   // "Twist freq" (v3 GFX value)
    readonly property real s: height / 2160   // the original is laid out for 3840x2160
    // Proportions toned down toward the real PS3 XMB: a flatter, thinner wave and smaller particles
    readonly property real waveMid: 0.55
    readonly property real waveAmp: 0.45
    readonly property real waveThick: 0.7
    readonly property real particleScale: 0.4

    FrameAnimation {
        running: root.running
        onTriggered: root.time += Math.min(frameTime, 0.1)
    }

    // Same curve as waveCenter() in the shader (and the particle control-point scripts)
    function waveCenter(x) {
        x = 1.0 - x;
        const t = time * freqC;
        return waveMid + waveAmp * (0.15 * Math.cos(x * 2.2 - t) + 0.02 * Math.cos(x * 2.2 + t)
                   + 0.07 * Math.cos(2.5 * (x * 2.2 + t)) + 0.01 * Math.cos(2.5 * (x * 2.2 - t)));
    }

    ShaderEffect {
        anchors.fill: parent
        property real time: root.time
        property real freqC: root.freqC
        property real freqT: root.freqT
        property real month: root.month
        property real night: root.night
        property real texelY: 1.0 / Math.max(height, 1)
        property color tint: root.waveColor
        property real sparkleGain: 1.32
        property real bokehGain: 0.43
        property size texel: Qt.size(1.0 / Math.max(width, 1), 1.0 / Math.max(height, 1))
        property real blurPx: 6 * root.s * root.particleScale
        property real waveMid: root.waveMid
        property real waveAmp: root.waveAmp
        property real waveThick: root.waveThick
        property var dayTex: Image { source: "Day.png"; smooth: true; visible: false }
        property var nightTex: Image { source: "Night.png"; smooth: true; visible: false }
        property var sparkleTex: ShaderEffectSource { sourceItem: sparkles; hideSource: true; live: true }
        property var bokehTex: ShaderEffectSource { sourceItem: bokeh; hideSource: true; live: true }
        fragmentShader: "xmb.frag.qsb"
    }

    // Particles, rebuilt from the original's particle files. Both use Wallpaper Engine's
    // "halo_6" sprite; their colour/opacity over life come from colortable.png and opacity_*.png
    // (colorchange, alphafade and oscillatealpha operators). They're drawn into hidden layers
    // that the shader adds on top, like the original's additive blending.
    ParticleSystem {
        id: ps
        anchors.fill: parent
        running: root.running
    }

    // "new_particle_system_copy1": 8 emitters along the wave, 480x480 boxes, size 12-30, life 3-8 s
    ImageParticle {
        id: sparkles
        anchors.fill: parent
        system: ps
        groups: ["sparkle"]
        source: "halo_6.png"
        colorTable: "colortable.png"
        opacityTable: "opacity_sparkle.png"
        color: Qt.rgba(0.9706, 0.9157, 0.9588, 1)   // colorrandom between (253,255,234) and (242,212,255)
        redVariation: 0.022; greenVariation: 0.084; blueVariation: 0.041
        entryEffect: ImageParticle.None
    }
    Repeater {
        model: [30, 25, 22, 18, 18, 22, 25, 30]
        Emitter {
            required property int index
            required property var modelData
            system: ps
            group: "sparkle"
            readonly property real xpos: (2 * index + 1) / 16
            width: 480 * root.s; height: 480 * root.s * root.waveThick
            x: xpos * root.width - width / 2
            y: root.waveCenter(xpos) * root.height - height / 2
            emitRate: modelData
            lifeSpan: 5000; lifeSpanVariation: 2000
            size: 15 * root.s * root.particleScale; sizeVariation: 3 * root.s * root.particleScale
            velocity: PointDirection { xVariation: 50 * root.s; yVariation: 50 * root.s }
        }
    }

    // "outoffocus": a few big faint discs, mostly at the left and right edges, size 65-110
    ImageParticle {
        id: bokeh
        anchors.fill: parent
        system: ps
        groups: ["bokeh"]
        source: "halo_6.png"
        colorTable: "colortable.png"
        opacityTable: "opacity_bokeh.png"
        color: Qt.rgba(0.9706, 0.9157, 0.9588, 1)
        redVariation: 0.022; greenVariation: 0.084; blueVariation: 0.041
        alpha: 0.62; alphaVariation: 0.12              // alpharandom 0.5-1, skewed low
        entryEffect: ImageParticle.None
    }
    Repeater {
        // [x position, control point x, rate] - the first two emitters both follow control point 1
        model: [[1, 3, 2.2], [3, 3, 1.3], [5, 5, 0.5], [7, 7, 0.2], [9, 9, 0.2], [11, 11, 0.2], [13, 13, 0.4], [15, 15, 0.9]]
        Emitter {
            required property var modelData
            system: ps
            group: "bokeh"
            width: 480 * root.s; height: 400 * root.s * root.waveThick
            x: modelData[0] / 16 * root.width - width / 2
            y: root.waveCenter(modelData[1] / 16) * root.height - height / 2
            emitRate: modelData[2]
            lifeSpan: 5000; lifeSpanVariation: 2000
            size: 80 * root.s * root.particleScale; sizeVariation: 12 * root.s * root.particleScale
            velocity: PointDirection { xVariation: 50 * root.s; yVariation: 50 * root.s }
        }
    }
}
