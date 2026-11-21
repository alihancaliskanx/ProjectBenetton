import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

ApplicationWindow {
    id: root
    visible: true
    width: 1280
    height: 800
    minimumWidth: 960
    minimumHeight: 620
    title: "Polyglot Territory Canvas"
    color: "#0E1014"

    Material.theme: Material.Dark
    Material.accent: "#008B47"

    property string apiBase: "http://127.0.0.1:7878"
    property bool connected: false
    property bool inFlight: false
    property bool paused: false
    property int tick: 0
    property int tickMs: 80
    property int gridWidth: 96
    property int gridHeight: 64
    property int totalCells: 6144
    property int paintedCells: 0
    property string gridData: ""
    property var fightersRaw: []
    property var colorByCode: ({})
    property int aliveCount: 0
    property int elimIn: 0
    property string dangerCode: ""
    property string lastEvent: ""
    property var winner: null

    ListModel {
        id: catalogModel
    }

    function sendControl(action) {
        var xhr = new XMLHttpRequest()
        xhr.open("GET", root.apiBase + "/control?action=" + action)
        xhr.send()
    }

    function fetchState() {
        if (root.inFlight) return
        root.inFlight = true

        var xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            root.inFlight = false
            if (xhr.status === 200) {
                try {
                    var data = JSON.parse(xhr.responseText)
                    applyState(data)
                    root.connected = true
                } catch (e) {
                    root.connected = false
                }
            } else {
                root.connected = false
            }
        }
        xhr.open("GET", root.apiBase + "/state")
        xhr.send()
    }

    function applyState(data) {
        root.tick = data.tick || 0
        root.paused = !!data.paused
        root.tickMs = data.tick_ms || 80
        root.gridWidth = data.width || 72
        root.gridHeight = data.height || 48
        root.totalCells = data.total_cells || 1
        root.paintedCells = data.painted_cells || 0
        root.elimIn = data.elim_in || 0
        root.dangerCode = data.danger_code || ""
        root.lastEvent = data.last_event || ""
        root.winner = data.winner || null
        root.gridData = data.grid || ""

        var fighters = data.fighters || []
        root.fightersRaw = fighters

        var cmap = {}
        var alive = 0
        for (var i = 0; i < fighters.length; i++) {
            cmap[fighters[i].code] = fighters[i].color
            if (fighters[i].alive && !fighters[i].eliminated) alive++
        }
        root.colorByCode = cmap
        root.aliveCount = alive

        var sorted = fighters.slice().sort(function(a, b) {
            if (!!a.eliminated !== !!b.eliminated) return a.eliminated ? 1 : -1
            if (a.eliminated && b.eliminated) return (a.rank || 99) - (b.rank || 99)
            if (b.cells !== a.cells) return b.cells - a.cells
            return a.code < b.code ? -1 : 1
        })

        for (var j = 0; j < sorted.length; j++) {
            var f = sorted[j]
            var entry = {
                code: f.code,
                name: f.name,
                badge: f.badge,
                role: f.role || "",
                colorHex: f.color,
                pid: f.pid,
                alive: !!f.alive,
                eliminated: !!f.eliminated,
                rank: f.rank || 0,
                status: f.status,
                cells: f.cells,
                captures: f.captures || 0,
                share: f.share,
                moves: f.moves,
                latencyUs: f.latency_us
            }
            if (j < catalogModel.count) {
                catalogModel.set(j, entry)
            } else {
                catalogModel.append(entry)
            }
        }
        while (catalogModel.count > sorted.length) {
            catalogModel.remove(catalogModel.count - 1)
        }

        arenaCanvas.requestPaint()
        shareStrip.requestPaint()
    }

    function formatLatency(us) {
        if (us >= 1000) return (us / 1000.0).toFixed(1) + " ms"
        return us + " µs"
    }

    Timer {
        interval: 65
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.fetchState()
    }

    Shortcut {
        sequence: "Space"
        context: Qt.ApplicationShortcut
        onActivated: root.sendControl("toggle")
    }
    Shortcut {
        sequence: "R"
        context: Qt.ApplicationShortcut
        onActivated: root.sendControl("reset")
    }
    Shortcut {
        sequence: "+"
        context: Qt.ApplicationShortcut
        onActivated: root.sendControl("faster")
    }
    Shortcut {
        sequence: "="
        context: Qt.ApplicationShortcut
        onActivated: root.sendControl("faster")
    }
    Shortcut {
        sequence: "-"
        context: Qt.ApplicationShortcut
        onActivated: root.sendControl("slower")
    }
    Shortcut {
        sequence: "Q"
        context: Qt.ApplicationShortcut
        onActivated: Qt.quit()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // Editorial header bar
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            color: "#14171D"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                spacing: 16

                Rectangle {
                    color: "#008B47"
                    radius: 3
                    Layout.preferredHeight: 36
                    Layout.preferredWidth: brandLabel.implicitWidth + 24

                    Text {
                        id: brandLabel
                        anchors.centerIn: parent
                        text: "POLYGLOT CANVAS"
                        color: "#FFFFFF"
                        font.pixelSize: 15
                        font.bold: true
                        font.letterSpacing: 1.4
                    }
                }

                Text {
                    text: "LIVE TERRITORY ARENA"
                    color: "#8E96A4"
                    font.pixelSize: 12
                    font.letterSpacing: 1.2
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: root.connected
                          ? ("TICK " + root.tick
                             + "   •   " + root.aliveCount + "/" + root.fightersRaw.length + " LIVE"
                             + (root.winner ? ("   •   WINNER: " + root.winner.name) : ("   •   ELIM IN " + root.elimIn))
                             + "   •   " + root.tickMs + " ms")
                          : "WAITING FOR ENGINE (" + root.apiBase + ")"
                    color: root.winner ? "#FFD166" : (root.connected ? "#D7DCE5" : "#FF6B6B")
                    font.pixelSize: 12
                    font.family: "monospace"
                }

                RowLayout {
                    spacing: 6

                    Button {
                        text: root.paused ? "Resume" : "Pause"
                        implicitHeight: 32
                        onClicked: root.sendControl("toggle")
                    }
                    Button {
                        text: "Reset"
                        implicitHeight: 32
                        onClicked: root.sendControl("reset")
                    }
                    Button {
                        text: "-"
                        implicitWidth: 34
                        implicitHeight: 32
                        onClicked: root.sendControl("slower")
                    }
                    Button {
                        text: "+"
                        implicitWidth: 34
                        implicitHeight: 32
                        onClicked: root.sendControl("faster")
                    }
                }
            }
        }

        // Proportional color domination strip
        Canvas {
            id: shareStrip
            Layout.fillWidth: true
            Layout.preferredHeight: 8
            onPaint: {
                var ctx = getContext("2d")
                ctx.fillStyle = "#1D212A"
                ctx.fillRect(0, 0, width, height)
                var total = Math.max(1, root.totalCells)
                var x = 0
                for (var i = 0; i < catalogModel.count; i++) {
                    var item = catalogModel.get(i)
                    var segW = (item.cells / total) * width
                    if (segW > 0.5) {
                        ctx.fillStyle = item.colorHex
                        ctx.fillRect(x, 0, segW, height)
                        x += segW
                    }
                }
            }
        }

        // Main split workspace
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 14
            Layout.margins: 14

            // Left: Territory Canvas
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "#14171D"
                border.color: "#232834"
                border.width: 1
                radius: 4

                Canvas {
                    id: arenaCanvas
                    anchors.fill: parent
                    anchors.margins: 12

                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.fillStyle = "#0B0D11"
                        ctx.fillRect(0, 0, width, height)

                        var gw = root.gridWidth
                        var gh = root.gridHeight
                        if (gw <= 0 || gh <= 0) return

                        var cell = Math.floor(Math.min(width / gw, height / gh))
                        if (cell < 2) cell = 2
                        var boardW = cell * gw
                        var boardH = cell * gh
                        var ox = Math.floor((width - boardW) / 2)
                        var oy = Math.floor((height - boardH) / 2)

                        // Board backdrop
                        ctx.fillStyle = "#151922"
                        ctx.fillRect(ox, oy, boardW, boardH)

                        // Group cells by code to minimize fillStyle switches
                        var grid = root.gridData
                        var buckets = {}
                        var len = Math.min(grid.length, gw * gh)
                        for (var idx = 0; idx < len; idx++) {
                            var ch = grid.charAt(idx)
                            if (ch === ".") continue
                            if (!buckets[ch]) buckets[ch] = []
                            buckets[ch].push(idx)
                        }

                        var cmap = root.colorByCode
                        var pad = cell >= 6 ? 1 : 0
                        var drawSize = Math.max(1, cell - pad)

                        for (var code in buckets) {
                            ctx.fillStyle = cmap[code] || "#FFFFFF"
                            var list = buckets[code]
                            for (var k = 0; k < list.length; k++) {
                                var pos = list[k]
                                var gx = pos % gw
                                var gy = Math.floor(pos / gw)
                                ctx.fillRect(ox + gx * cell, oy + gy * cell, drawSize, drawSize)
                            }
                        }

                        // Draw active fighter heads with high-contrast markers
                        var fighters = root.fightersRaw
                        ctx.font = "bold 10px monospace"
                        ctx.textBaseline = "middle"
                        for (var fIdx = 0; fIdx < fighters.length; fIdx++) {
                            var f = fighters[fIdx]
                            if (f.eliminated || !f.alive) continue
                            var fx = ox + f.x * cell
                            var fy = oy + f.y * cell

                            ctx.strokeStyle = "#FFFFFF"
                            ctx.lineWidth = 2
                            ctx.strokeRect(fx - 1, fy - 1, cell + 1, cell + 1)

                            ctx.fillStyle = "#0E1014"
                            ctx.fillRect(fx + 2, fy + 2, Math.max(2, cell - 4), Math.max(2, cell - 4))

                            // Compact badge pill near cursor
                            var label = f.badge
                            var tx = Math.min(ox + boardW - 34, fx + cell + 4)
                            var ty = Math.max(oy + 10, fy + cell / 2)
                            ctx.fillStyle = "rgba(14, 16, 20, 0.85)"
                            ctx.fillRect(tx - 3, ty - 7, label.length * 7 + 6, 14)
                            ctx.fillStyle = "#FFFFFF"
                            ctx.fillText(label, tx, ty)
                        }

                        // Outer frame
                        ctx.strokeStyle = "#2E3545"
                        ctx.lineWidth = 1
                        ctx.strokeRect(ox - 0.5, oy - 0.5, boardW + 1, boardH + 1)
                    }
                }

                // Winner overlay banner
                Rectangle {
                    visible: root.winner !== null
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 48, 460)
                    height: 140
                    color: "#EE14171D"
                    border.color: root.winner ? root.winner.color : "#FFD166"
                    border.width: 3
                    radius: 6

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 8

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "LAST LANGUAGE STANDING"
                            color: "#8E96A4"
                            font.pixelSize: 11
                            font.letterSpacing: 1.6
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.winner ? (root.winner.name + "  [" + root.winner.role + "]") : ""
                            color: root.winner ? root.winner.color : "#FFFFFF"
                            font.pixelSize: 22
                            font.bold: true
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.winner ? (root.winner.cells + " px  •  +" + root.winner.captures + " cap   •   Press R for New Match") : ""
                            color: "#D7DCE5"
                            font.pixelSize: 12
                            font.family: "monospace"
                        }
                    }
                }
            }

            // Right: Live Roster Sidebar
            Rectangle {
                Layout.preferredWidth: 340
                Layout.fillHeight: true
                color: "#14171D"
                border.color: "#232834"
                border.width: 1
                radius: 4

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "CATALOG ROSTER"
                            color: "#FFFFFF"
                            font.pixelSize: 13
                            font.bold: true
                            font.letterSpacing: 1.2
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: "SORTED BY AREA"
                            color: "#7A8394"
                            font.pixelSize: 10
                            font.letterSpacing: 0.8
                        }
                    }

                    ListView {
                        id: rosterList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 8
                        model: catalogModel

                        delegate: Rectangle {
                            width: rosterList.width
                            height: 82
                            opacity: model.eliminated ? 0.45 : 1.0
                            color: "#1B1F28"
                            border.color: (!model.eliminated && model.code === root.dangerCode) ? "#E63946" : "#272D3B"
                            border.width: (!model.eliminated && model.code === root.dangerCode) ? 2 : 1
                            radius: 3

                            // Left color swatch bar
                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: 7
                                color: model.colorHex
                                radius: 2
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 12
                                anchors.topMargin: 8
                                anchors.bottomMargin: 8
                                spacing: 5

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Rectangle {
                                        color: model.colorHex
                                        radius: 2
                                        Layout.preferredHeight: 18
                                        Layout.preferredWidth: badgeTxt.implicitWidth + 10
                                        Text {
                                            id: badgeTxt
                                            anchors.centerIn: parent
                                            text: model.badge
                                            color: "#0E1014"
                                            font.pixelSize: 10
                                            font.bold: true
                                        }
                                    }

                                    Text {
                                        text: model.role ? (model.name + " · " + model.role) : model.name
                                        color: "#F0F3F8"
                                        font.pixelSize: 12
                                        font.bold: true
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }

                                    Rectangle {
                                        width: 8
                                        height: 8
                                        radius: 4
                                        color: model.alive ? "#2ECC71" : "#E74C3C"
                                    }

                                    Text {
                                        text: model.share.toFixed(1) + "%"
                                        color: "#FFFFFF"
                                        font.pixelSize: 14
                                        font.bold: true
                                        font.family: "monospace"
                                    }
                                }

                                // Territory share bar
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 5
                                    color: "#11141B"
                                    radius: 2

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        width: Math.max(2, parent.width * Math.min(1.0, model.share / 100.0))
                                        color: model.colorHex
                                        radius: 2
                                    }
                                }

                                // Process telemetry row
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: model.eliminated
                                              ? ("#" + model.rank + " " + model.status)
                                              : ("PID " + model.pid + (model.code === root.dangerCode ? "  •  AT RISK" : "  •  " + model.status))
                                        color: (!model.eliminated && model.code === root.dangerCode) ? "#FF6B6B" : "#8A93A5"
                                        font.pixelSize: 10
                                        font.family: "monospace"
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: model.cells + " px  •  +" + model.captures + " cap  •  " + root.formatLatency(model.latencyUs)
                                        color: "#B4BCCB"
                                        font.pixelSize: 10
                                        font.family: "monospace"
                                    }
                                }
                            }
                        }
                    }

                    // Footer keyboard hints
                    Text {
                        Layout.fillWidth: true
                        text: "Keys: Space Pause  •  R Reset  •  +/- Speed  •  Q Quit"
                        color: "#6C7484"
                        font.pixelSize: 10
                        font.family: "monospace"
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }
        }
    }
}
