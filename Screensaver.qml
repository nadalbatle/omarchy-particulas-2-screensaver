pragma ComponentBehavior: Bound
import QtQuick

// 24,000 dots following formulas, in the spirit of the Amiga demos. No figure is
// drawn: each is the shape that all of them leave as they move.
Item {
  id: root

  property real time: 0
  property var colors: ({})
  // Starts at the top level and steps down until the machine keeps up.
  property int level: 4
  property int fps: [24, 30, 30, 60, 60][level]
  readonly property int echoes: [0, 2, 6, 3, 6][level]
  // A lap is 24 rounds of 20 s, each a figure and then the wordmark. It starts on the wordmark.
  readonly property real lap: 480
  readonly property real elapsed: time + lap - 3
  readonly property real clock: elapsed % lap
  // The order of the figures and their effects change every time, and on every lap.
  property real chance: Math.random() * 40
  readonly property real seed: chance + Math.floor(elapsed / lap) % 20 * 0.37

  // Counts the frames that reach the display, without asking for any.
  Connections {
    target: root.Window.window
    function onFrameSwapped() { pace.frames++ }
  }

  Timer {
    id: pace

    property int frames: 0
    property int slow: 0

    interval: 2000
    repeat: true
    running: root.level > 0
    onTriggered: {
      // No frames at all means the display is off, not slow. It takes two bad
      // counts in a row, so a single hiccup changes nothing.
      slow = frames > 0 && frames < root.fps * interval / 1000 * 0.65 ? slow + 1 : 0
      frames = 0
      if (slow > 1) {
        slow = 0
        root.level--
      }
    }
  }

  Rectangle {
    anchors.fill: parent
    color: root.colors.background ?? "#1a1b26"
  }

  // Where each particle goes in the wordmark: a pixel for each.
  Image { id: wordmark; visible: false; source: "letters.png"; smooth: false }

  // A mesh holds at most 65535 vertices, so each draws 8000 particles: every one
  // from first on, skipping by stride.
  component Particles: ShaderEffect {
    // 0 is dots, 1 an echo of them lag seconds ago, 2 halos and glints.
    property real kind: 0
    property real lag: 0
    property real first: 0
    property real stride: 1
    // On dark themes light adds up where paths cross.
    property real cover: root.colors.mode === "light" ? 1 : kind > 0 ? 0.2 : 0.6
    property variant letters: wordmark
    property color accent: root.colors.accent ?? "#7aa2f7"
    property color shine: root.colors.foreground ?? "#c0caf5"
    property size view: Qt.size(width, height)
    property real clock: root.clock
    property real seed: root.seed

    anchors.fill: parent
    cullMode: ShaderEffect.NoCulling
    mesh: GridMesh { resolution: Qt.size(8000 * 4 - 1, 1) }
    vertexShader: "particles.vert.qsb"
    fragmentShader: "particles.frag.qsb"
  }

  // The oldest echo is at the back.
  Repeater {
    model: 6

    Particles {
      required property int index

      visible: index >= 6 - root.echoes
      kind: 1
      lag: (6 - index) * 0.12
      first: index % 3
      stride: 3
    }
  }

  Particles {
    visible: root.level > 0
    kind: 2
    stride: 3
  }

  Repeater {
    model: 3

    Particles {
      required property int index

      first: index * 8000
    }
  }
}
