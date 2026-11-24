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
    property string screen: "title"
    property string enginePhase: "lobby"
    property int warmupReady: 0
    property int warmupTotal: 0
    property int warmupLeftMs: 0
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
    property var abilitiesCatalog: ["NONE", "FROST", "BOMB", "SHIELD", "SIPHON", "WIDE", "SHOCK"]
    property var behaviorsCatalog: ["NATIVE", "ROOK", "BISHOP", "KNIGHT", "TELEPORTER", "SPIRAL", "HUNTER", "DRUNKARD", "SPRINTER", "BOMBER"]
    property int inspectedIndex: 0
    property int selectedCount: 0
    property int cfgWidth: 96
    property int cfgHeight: 64
    property int cfgTickMs: 80
    property int cfgElim: 100

    ListModel {
        id: catalogModel
    }

    ListModel {
        id: lobbyModel
    }

    function sendControl(action) {
        var xhr = new XMLHttpRequest()
        xhr.open("GET", root.apiBase + "/control?action=" + action)
        xhr.send()
    }

    function recountSelected() {
        var c = 0
        for (var i = 0; i < lobbyModel.count; i++) {
            if (lobbyModel.get(i).selected) c++
        }
        root.selectedCount = c
    }

    function setAllSelected(val) {
        for (var i = 0; i < lobbyModel.count; i++) {
            lobbyModel.setProperty(i, "selected", val)
        }
        root.recountSelected()
    }

    function selectRandomEight() {
        var n = lobbyModel.count
        var indices = []
        for (var i = 0; i < n; i++) {
            indices.push(i)
            lobbyModel.setProperty(i, "selected", false)
        }
        for (var k = indices.length - 1; k > 0; k--) {
            var r = Math.floor(Math.random() * (k + 1))
            var tmp = indices[k]
            indices[k] = indices[r]
            indices[r] = tmp
        }
        var take = Math.min(8, n)
        for (var m = 0; m < take; m++) {
            lobbyModel.setProperty(indices[m], "selected", true)
        }
        root.recountSelected()
    }

    function applyBehaviorToAll(beh) {
        for (var i = 0; i < lobbyModel.count; i++) {
            lobbyModel.setProperty(i, "behavior", beh)
        }
    }

    function applyAbilityToAll(ab) {
        for (var i = 0; i < lobbyModel.count; i++) {
            lobbyModel.setProperty(i, "ability", ab)
        }
    }

    function resetLobbyDefaults() {
        for (var i = 0; i < lobbyModel.count; i++) {
            var item = lobbyModel.get(i)
            lobbyModel.setProperty(i, "selected", true)
            lobbyModel.setProperty(i, "behavior", "NATIVE")
            lobbyModel.setProperty(i, "ability", item.defaultAbility)
        }
        root.recountSelected()
    }

    function startConfiguredMatch(quickAll) {
        var parts = []
        for (var i = 0; i < lobbyModel.count; i++) {
            var item = lobbyModel.get(i)
            if (quickAll || item.selected) {
                var beh = quickAll ? "NATIVE" : item.behavior
                var ab = quickAll ? item.defaultAbility : item.ability
                parts.push(item.code + ":" + beh + ":" + ab)
            }
        }
        if (!quickAll && parts.length < 2) return
        var url = root.apiBase + "/start?width=" + root.cfgWidth
                + "&height=" + root.cfgHeight
                + "&tick_ms=" + root.cfgTickMs
                + "&elim=" + root.cfgElim
        if (parts.length > 0) {
            url += "&fighters=" + parts.join(",")
        }
        var xhr = new XMLHttpRequest()
        xhr.open("GET", url)
        xhr.send()
        root.screen = "arena"
    }

    function returnToLobby() {
        root.sendControl("lobby")
        root.screen = "lobby"
    }

    function abilityDesc(a) {
        switch (a) {
        case "FROST": return "Freezes nearby unshielded enemies for 10 ticks on contact or special."
        case "BOMB": return "Detonates a diamond radius-2 blast (costs 6 energy)."
        case "SHIELD": return "Blocks enemy steals and clashes for 16 ticks (costs 5 energy)."
        case "SIPHON": return "Drains enemy energy and captures a 3x3 zone around target."
        case "WIDE": return "Paints a 2x2 brush per step for 12 ticks (costs 5 energy)."
        case "SHOCK": return "Pushes nearby enemy 4 cells away, paints a bolt, freezes 4 ticks."
        default: return "No active or passive special ability."
        }
    }

    function behaviorDesc(b) {
        switch (b) {
        case "ROOK": return "Moves in orthogonal lines; dashes along open corridors."
        case "BISHOP": return "Moves along diagonals across the board."
        case "KNIGHT": return "Performs L-shaped knight jumps over territory."
        case "TELEPORTER": return "Warps across the arena when energy >= 2."
        case "SPIRAL": return "Expands outward in tightening rectangular spirals."
        case "HUNTER": return "Prioritizes enemy territory and chases contested cells."
        case "DRUNKARD": return "Erratic 8-way walk biased away from walls."
        case "SPRINTER": return "Spends energy immediately on 2-step dashes."
        case "BOMBER": return "Saves energy to trigger frequent 5-cell bursts."
        default: return "Uses the language's own native algorithm and RNG."
        }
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
        root.enginePhase = data.phase || "lobby"
        root.warmupReady = data.warmup_ready || 0
        root.warmupTotal = data.warmup_total || 0
        root.warmupLeftMs = data.warmup_left_ms || 0
        root.tick = data.tick || 0
        root.paused = !!data.paused
        root.tickMs = data.tick_ms || 80
        root.gridWidth = data.width || 96
        root.gridHeight = data.height || 64
        root.totalCells = data.total_cells || 1
        root.paintedCells = data.painted_cells || 0
        root.elimIn = data.elim_in || 0
        root.dangerCode = data.danger_code || ""
        root.lastEvent = data.last_event || ""
        root.winner = data.winner || null
        root.gridData = data.grid || ""

        if (data.abilities && data.abilities.length > 0) {
            root.abilitiesCatalog = data.abilities
        }
        if (data.behaviors && data.behaviors.length > 0) {
            root.behaviorsCatalog = data.behaviors
        }
        if (lobbyModel.count === 0 && data.roster && data.roster.length > 0) {
            for (var r = 0; r < data.roster.length; r++) {
                var item = data.roster[r]
                lobbyModel.append({
                    code: item.code,
                    name: item.name,
                    badge: item.badge,
                    colorHex: item.color,
                    role: item.role || "",
                    wire: item.wire || "std",
                    defaultAbility: item.ability || "NONE",
                    ability: item.ability || "NONE",
                    behavior: "NATIVE",
                    selected: true
                })
            }
            root.recountSelected()
        }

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
                ability: f.ability || "NONE",
                behavior: f.behavior || "NATIVE",
                colorHex: f.color,
                pid: f.pid,
                alive: !!f.alive,
                ready: !!f.ready,
                eliminated: !!f.eliminated,
                rank: f.rank || 0,
                status: f.status,
                cells: f.cells,
                captures: f.captures || 0,
                energy: f.energy || 0,
                frozenTicks: f.frozen_ticks || 0,
                shieldTicks: f.shield_ticks || 0,
                wideTicks: f.wide_ticks || 0,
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

        if (root.screen === "arena") {
            arenaCanvas.requestPaint()
            shareStrip.requestPaint()
        }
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
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        onActivated: {
            if (root.screen === "arena") root.returnToLobby()
            else if (root.screen === "lobby") root.screen = "title"
        }
    }
    Shortcut {
        sequence: "Space"
        context: Qt.ApplicationShortcut
        enabled: root.screen === "arena"
        onActivated: root.sendControl("toggle")
    }
    Shortcut {
        sequence: "R"
        context: Qt.ApplicationShortcut
        enabled: root.screen === "arena"
        onActivated: root.sendControl("reset")
    }
    Shortcut {
        sequence: "+"
        context: Qt.ApplicationShortcut
        enabled: root.screen === "arena"
        onActivated: root.sendControl("faster")
    }
    Shortcut {
        sequence: "="
        context: Qt.ApplicationShortcut
        enabled: root.screen === "arena"
        onActivated: root.sendControl("faster")
    }
    Shortcut {
        sequence: "-"
        context: Qt.ApplicationShortcut
        enabled: root.screen === "arena"
        onActivated: root.sendControl("slower")
    }
    Shortcut {
        sequence: "Q"
        context: Qt.ApplicationShortcut
        onActivated: Qt.quit()
    }

    // Screen 1: Title Screen
    Item {
        visible: root.screen === "title"
        anchors.fill: parent

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 64, 620)
            height: 360
            color: "#14171D"
            border.color: "#252B38"
            border.width: 1
            radius: 8

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 36
                spacing: 18

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    color: "#008B47"
                    radius: 3
                    Layout.preferredHeight: 32
                    Layout.preferredWidth: titleBadgeTxt.implicitWidth + 28
                    Text {
                        id: titleBadgeTxt
                        anchors.centerIn: parent
                        text: "POLYGLOT TERRITORY CANVAS"
                        color: "#FFFFFF"
                        font.pixelSize: 13
                        font.bold: true
                        font.letterSpacing: 1.8
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "27 Languages. Real Processes. One Grid."
                    color: "#F0F3F8"
                    font.pixelSize: 24
                    font.bold: true
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Configure any combination of programming languages, movement behaviors, and special abilities."
                    color: "#8E96A4"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    Layout.fillWidth: true
                }

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    color: "#1B1F28"
                    border.color: root.connected ? "#2ECC71" : "#FF6B6B"
                    border.width: 1
                    radius: 14
                    Layout.preferredHeight: 28
                    Layout.preferredWidth: connLabel.implicitWidth + 24

                    Text {
                        id: connLabel
                        anchors.centerIn: parent
                        text: root.connected
                              ? ("ENGINE ONLINE  •  " + lobbyModel.count + " LANGUAGES READY")
                              : ("CONNECTING TO ENGINE (" + root.apiBase + ")")
                        color: root.connected ? "#2ECC71" : "#FF6B6B"
                        font.pixelSize: 11
                        font.family: "monospace"
                    }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 14

                    Button {
                        text: "PLAY  (LOBBY)"
                        highlighted: true
                        enabled: root.connected && lobbyModel.count >= 2
                        implicitWidth: 200
                        implicitHeight: 46
                        font.bold: true
                        onClicked: root.screen = "lobby"
                    }

                    Button {
                        text: "QUICK MATCH (ALL)"
                        enabled: root.connected && lobbyModel.count >= 2
                        implicitWidth: 200
                        implicitHeight: 46
                        onClicked: root.startConfiguredMatch(true)
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Press Q to Quit"
                    color: "#6C7484"
                    font.pixelSize: 11
                    font.family: "monospace"
                }
            }
        }
    }

    // Screen 2: Lobby & Loadout Configurator
    ColumnLayout {
        visible: root.screen === "lobby"
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            color: "#14171D"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                spacing: 12

                Button {
                    text: "← Title (Esc)"
                    implicitHeight: 34
                    onClicked: root.screen = "title"
                }

                Text {
                    text: "MATCH LOBBY"
                    color: "#FFFFFF"
                    font.pixelSize: 15
                    font.bold: true
                    font.letterSpacing: 1.4
                }

                Rectangle {
                    color: "#1B1F28"
                    border.color: "#2B3242"
                    radius: 3
                    Layout.preferredHeight: 28
                    Layout.preferredWidth: selCountTxt.implicitWidth + 20
                    Text {
                        id: selCountTxt
                        anchors.centerIn: parent
                        text: root.selectedCount + " / " + lobbyModel.count + " SELECTED"
                        color: root.selectedCount >= 2 ? "#2ECC71" : "#FF6B6B"
                        font.pixelSize: 11
                        font.family: "monospace"
                    }
                }

                Button {
                    text: "All"
                    implicitHeight: 30
                    onClicked: root.setAllSelected(true)
                }
                Button {
                    text: "Clear"
                    implicitHeight: 30
                    onClicked: root.setAllSelected(false)
                }
                Button {
                    text: "Random 8"
                    implicitHeight: 30
                    onClicked: root.selectRandomEight()
                }
                Button {
                    text: "Defaults"
                    implicitHeight: 30
                    onClicked: root.resetLobbyDefaults()
                }

                Item { Layout.fillWidth: true }

                Button {
                    text: root.selectedCount >= 2 ? ("LAUNCH ARENA (" + root.selectedCount + ") ▶") : "SELECT AT LEAST 2"
                    highlighted: true
                    enabled: root.connected && root.selectedCount >= 2
                    implicitHeight: 38
                    font.bold: true
                    onClicked: root.startConfiguredMatch(false)
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 14
            spacing: 14

            // Left: Selectable language list
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "#14171D"
                border.color: "#232834"
                border.width: 1
                radius: 4

                ListView {
                    id: lobbyList
                    anchors.fill: parent
                    anchors.margins: 10
                    clip: true
                    spacing: 6
                    model: lobbyModel

                    delegate: Rectangle {
                        width: lobbyList.width
                        height: 54
                        color: root.inspectedIndex === index ? "#212734" : "#1A1E27"
                        border.color: root.inspectedIndex === index ? model.colorHex : "#262C3A"
                        border.width: root.inspectedIndex === index ? 2 : 1
                        radius: 4
                        opacity: model.selected ? 1.0 : 0.48

                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.inspectedIndex = index
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 12
                            spacing: 10

                            CheckBox {
                                checked: model.selected
                                onToggled: {
                                    lobbyModel.setProperty(index, "selected", checked)
                                    root.recountSelected()
                                }
                            }

                            Rectangle {
                                width: 5
                                Layout.fillHeight: true
                                Layout.topMargin: 6
                                Layout.bottomMargin: 6
                                color: model.colorHex
                                radius: 2
                            }

                            Rectangle {
                                color: model.colorHex
                                radius: 2
                                Layout.preferredHeight: 22
                                Layout.preferredWidth: Math.max(40, lbBadge.implicitWidth + 12)
                                Text {
                                    id: lbBadge
                                    anchors.centerIn: parent
                                    text: model.badge
                                    color: "#0E1014"
                                    font.pixelSize: 11
                                    font.bold: true
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    text: model.name
                                    color: "#F0F3F8"
                                    font.pixelSize: 13
                                    font.bold: true
                                }
                                Text {
                                    text: model.role + "  •  wire:" + model.wire
                                    color: "#8A93A5"
                                    font.pixelSize: 10
                                    font.family: "monospace"
                                }
                            }

                            Rectangle {
                                color: "#11141B"
                                border.color: "#2E3545"
                                radius: 3
                                Layout.preferredHeight: 24
                                Layout.preferredWidth: behTag.implicitWidth + 14
                                Text {
                                    id: behTag
                                    anchors.centerIn: parent
                                    text: model.behavior
                                    color: "#B4BCCB"
                                    font.pixelSize: 10
                                    font.family: "monospace"
                                }
                            }

                            Rectangle {
                                color: "#11141B"
                                border.color: model.ability === "NONE" ? "#2E3545" : "#008B47"
                                radius: 3
                                Layout.preferredHeight: 24
                                Layout.preferredWidth: abTag.implicitWidth + 14
                                Text {
                                    id: abTag
                                    anchors.centerIn: parent
                                    text: model.ability
                                    color: model.ability === "NONE" ? "#6C7484" : "#2ECC71"
                                    font.pixelSize: 10
                                    font.bold: model.ability !== "NONE"
                                    font.family: "monospace"
                                }
                            }
                        }
                    }
                }
            }

            // Right: Language Configurator + Match Settings
            ColumnLayout {
                Layout.preferredWidth: 420
                Layout.fillHeight: true
                spacing: 12

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: "#14171D"
                    border.color: "#232834"
                    border.width: 1
                    radius: 4

                    ColumnLayout {
                        id: inspectorCol
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10

                        property var currentItem: (root.inspectedIndex >= 0 && root.inspectedIndex < lobbyModel.count)
                                                  ? lobbyModel.get(root.inspectedIndex) : null

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            Rectangle {
                                visible: inspectorCol.currentItem !== null
                                width: 12
                                height: 28
                                radius: 2
                                color: inspectorCol.currentItem ? inspectorCol.currentItem.colorHex : "#FFFFFF"
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    text: inspectorCol.currentItem
                                          ? inspectorCol.currentItem.name
                                          : "No Language Selected"
                                    color: "#FFFFFF"
                                    font.pixelSize: 16
                                    font.bold: true
                                }
                                Text {
                                    text: inspectorCol.currentItem
                                          ? ("Native role: " + inspectorCol.currentItem.role)
                                          : ""
                                    color: "#8E96A4"
                                    font.pixelSize: 11
                                }
                            }
                        }

                        Text {
                            text: "MOVEMENT BEHAVIOR"
                            color: "#8E96A4"
                            font.pixelSize: 11
                            font.bold: true
                            font.letterSpacing: 1.0
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: root.behaviorsCatalog
                                delegate: Button {
                                    property string curBeh: (root.inspectedIndex >= 0 && root.inspectedIndex < lobbyModel.count)
                                                            ? lobbyModel.get(root.inspectedIndex).behavior : "NATIVE"
                                    text: modelData
                                    highlighted: curBeh === modelData
                                    implicitHeight: 30
                                    font.pixelSize: 11
                                    onClicked: {
                                        if (root.inspectedIndex >= 0 && root.inspectedIndex < lobbyModel.count) {
                                            lobbyModel.setProperty(root.inspectedIndex, "behavior", modelData)
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            color: "#B4BCCB"
                            font.pixelSize: 11
                            text: (root.inspectedIndex >= 0 && root.inspectedIndex < lobbyModel.count)
                                  ? root.behaviorDesc(lobbyModel.get(root.inspectedIndex).behavior)
                                  : ""
                        }

                        Text {
                            text: "SPECIAL ABILITY"
                            color: "#8E96A4"
                            font.pixelSize: 11
                            font.bold: true
                            font.letterSpacing: 1.0
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: root.abilitiesCatalog
                                delegate: Button {
                                    property string curAb: (root.inspectedIndex >= 0 && root.inspectedIndex < lobbyModel.count)
                                                           ? lobbyModel.get(root.inspectedIndex).ability : "NONE"
                                    text: modelData
                                    highlighted: curAb === modelData
                                    implicitHeight: 30
                                    font.pixelSize: 11
                                    onClicked: {
                                        if (root.inspectedIndex >= 0 && root.inspectedIndex < lobbyModel.count) {
                                            lobbyModel.setProperty(root.inspectedIndex, "ability", modelData)
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            color: "#2ECC71"
                            font.pixelSize: 11
                            text: (root.inspectedIndex >= 0 && root.inspectedIndex < lobbyModel.count)
                                  ? root.abilityDesc(lobbyModel.get(root.inspectedIndex).ability)
                                  : ""
                        }

                        Item { Layout.fillHeight: true }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Button {
                                Layout.fillWidth: true
                                text: "Apply Behavior to All"
                                implicitHeight: 32
                                font.pixelSize: 11
                                onClicked: {
                                    if (root.inspectedIndex >= 0 && root.inspectedIndex < lobbyModel.count) {
                                        root.applyBehaviorToAll(lobbyModel.get(root.inspectedIndex).behavior)
                                    }
                                }
                            }
                            Button {
                                Layout.fillWidth: true
                                text: "Apply Ability to All"
                                implicitHeight: 32
                                font.pixelSize: 11
                                onClicked: {
                                    if (root.inspectedIndex >= 0 && root.inspectedIndex < lobbyModel.count) {
                                        root.applyAbilityToAll(lobbyModel.get(root.inspectedIndex).ability)
                                    }
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 196
                    color: "#14171D"
                    border.color: "#232834"
                    border.width: 1
                    radius: 4

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 8

                        Text {
                            text: "MATCH SETTINGS"
                            color: "#FFFFFF"
                            font.pixelSize: 12
                            font.bold: true
                            font.letterSpacing: 1.1
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "Grid"; color: "#8E96A4"; font.pixelSize: 11; Layout.preferredWidth: 56 }
                            Button {
                                text: "72x48"; highlighted: root.cfgWidth === 72; implicitHeight: 28
                                onClicked: { root.cfgWidth = 72; root.cfgHeight = 48 }
                            }
                            Button {
                                text: "96x64"; highlighted: root.cfgWidth === 96; implicitHeight: 28
                                onClicked: { root.cfgWidth = 96; root.cfgHeight = 64 }
                            }
                            Button {
                                text: "120x80"; highlighted: root.cfgWidth === 120; implicitHeight: 28
                                onClicked: { root.cfgWidth = 120; root.cfgHeight = 80 }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "Speed"; color: "#8E96A4"; font.pixelSize: 11; Layout.preferredWidth: 56 }
                            Repeater {
                                model: [40, 60, 80, 120]
                                delegate: Button {
                                    text: modelData + "ms"
                                    highlighted: root.cfgTickMs === modelData
                                    implicitHeight: 28
                                    onClicked: root.cfgTickMs = modelData
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "Elim"; color: "#8E96A4"; font.pixelSize: 11; Layout.preferredWidth: 56 }
                            Repeater {
                                model: [0, 60, 100, 150]
                                delegate: Button {
                                    text: modelData === 0 ? "Off" : (modelData + "t")
                                    highlighted: root.cfgElim === modelData
                                    implicitHeight: 28
                                    onClicked: root.cfgElim = modelData
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Screen 3: Live Arena
    ColumnLayout {
        visible: root.screen === "arena"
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
                          ? (root.enginePhase === "warmup"
                             ? ("WARMUP " + root.warmupReady + "/" + root.warmupTotal + " READY   •   " + (root.warmupLeftMs / 1000.0).toFixed(1) + "s")
                             : ("TICK " + root.tick
                                + "   •   " + root.aliveCount + "/" + root.fightersRaw.length + " LIVE"
                                + (root.winner ? ("   •   WINNER: " + root.winner.name)
                                               : (root.elimIn > 0 ? ("   •   ELIM IN " + root.elimIn) : ""))
                                + "   •   " + root.tickMs + " ms"))
                          : "WAITING FOR ENGINE (" + root.apiBase + ")"
                    color: root.winner ? "#FFD166" : (root.enginePhase === "warmup" ? "#4CC9F0" : (root.connected ? "#D7DCE5" : "#FF6B6B"))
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
                    Button {
                        text: "Lobby (Esc)"
                        implicitHeight: 32
                        onClicked: root.returnToLobby()
                    }
                }
            }
        }

        // Live event ticker bar
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 24
            color: "#101319"
            visible: root.lastEvent.length > 0

            Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 18
                anchors.right: parent.right
                anchors.rightMargin: 18
                text: "EVENT  •  " + root.lastEvent
                color: "#FFD166"
                font.pixelSize: 11
                font.family: "monospace"
                elide: Text.ElideRight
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

                        // Draw active fighter heads with status rings and high-contrast markers
                        var fighters = root.fightersRaw
                        ctx.font = "bold 10px monospace"
                        ctx.textBaseline = "middle"
                        for (var fIdx = 0; fIdx < fighters.length; fIdx++) {
                            var f = fighters[fIdx]
                            if (f.eliminated || !f.alive) continue
                            var fx = ox + f.x * cell
                            var fy = oy + f.y * cell

                            if ((f.shield_ticks || 0) > 0) {
                                ctx.strokeStyle = "#FFD166"
                                ctx.lineWidth = 2
                                ctx.strokeRect(fx - 3, fy - 3, cell + 5, cell + 5)
                            } else if ((f.wide_ticks || 0) > 0) {
                                ctx.strokeStyle = "#B5179E"
                                ctx.lineWidth = 2
                                ctx.strokeRect(fx - 2, fy - 2, cell + 3, cell + 3)
                            }

                            ctx.strokeStyle = (f.frozen_ticks || 0) > 0 ? "#4CC9F0" : "#FFFFFF"
                            ctx.lineWidth = 2
                            ctx.strokeRect(fx - 1, fy - 1, cell + 1, cell + 1)

                            ctx.fillStyle = (f.frozen_ticks || 0) > 0 ? "#1D4E68" : "#0E1014"
                            ctx.fillRect(fx + 2, fy + 2, Math.max(2, cell - 4), Math.max(2, cell - 4))

                            // Compact badge pill near cursor
                            var label = f.badge
                            var tx = Math.min(ox + boardW - 34, fx + cell + 4)
                            var ty = Math.max(oy + 10, fy + cell / 2)
                            ctx.fillStyle = "rgba(14, 16, 20, 0.85)"
                            ctx.fillRect(tx - 3, ty - 7, label.length * 7 + 6, 14)
                            ctx.fillStyle = (f.frozen_ticks || 0) > 0 ? "#4CC9F0" : "#FFFFFF"
                            ctx.fillText(label, tx, ty)
                        }

                        // Outer frame
                        ctx.strokeStyle = "#2E3545"
                        ctx.lineWidth = 1
                        ctx.strokeRect(ox - 0.5, oy - 0.5, boardW + 1, boardH + 1)
                    }
                }

                // Warmup overlay banner
                Rectangle {
                    visible: root.enginePhase === "warmup"
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 48, 420)
                    height: 112
                    color: "#EE14171D"
                    border.color: "#4CC9F0"
                    border.width: 2
                    radius: 6

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 8

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "WARMING UP RUNTIMES"
                            color: "#4CC9F0"
                            font.pixelSize: 15
                            font.bold: true
                            font.letterSpacing: 1.5
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.warmupReady + " / " + root.warmupTotal + " languages ready  •  " + (root.warmupLeftMs / 1000.0).toFixed(1) + "s"
                            color: "#D7DCE5"
                            font.pixelSize: 12
                            font.family: "monospace"
                        }
                    }
                }

                // Winner overlay banner
                Rectangle {
                    visible: root.winner !== null
                    anchors.centerIn: parent
                    width: Math.min(parent.width - 48, 480)
                    height: 176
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
                            text: root.winner ? (root.winner.name + "  [" + (root.winner.behavior !== "NATIVE" ? root.winner.behavior : root.winner.role) + "]") : ""
                            color: root.winner ? root.winner.color : "#FFFFFF"
                            font.pixelSize: 22
                            font.bold: true
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.winner ? (root.winner.cells + " px  •  +" + root.winner.captures + " cap  •  " + root.winner.ability) : ""
                            color: "#D7DCE5"
                            font.pixelSize: 12
                            font.family: "monospace"
                        }
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 10
                            Button {
                                text: "Rematch (R)"
                                highlighted: true
                                implicitHeight: 32
                                onClicked: root.sendControl("reset")
                            }
                            Button {
                                text: "Lobby (Esc)"
                                implicitHeight: 32
                                onClicked: root.returnToLobby()
                            }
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
                                        text: model.name + " · " + (model.behavior !== "NATIVE" ? model.behavior : model.role)
                                        color: "#F0F3F8"
                                        font.pixelSize: 12
                                        font.bold: true
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }

                                    Rectangle {
                                        visible: model.ability !== "NONE"
                                        color: "#11141B"
                                        border.color: "#2E3545"
                                        radius: 2
                                        Layout.preferredHeight: 16
                                        Layout.preferredWidth: sbAbTxt.implicitWidth + 8
                                        Text {
                                            id: sbAbTxt
                                            anchors.centerIn: parent
                                            text: model.ability
                                            color: "#2ECC71"
                                            font.pixelSize: 9
                                            font.bold: true
                                            font.family: "monospace"
                                        }
                                    }

                                    Rectangle {
                                        width: 8
                                        height: 8
                                        radius: 4
                                        color: model.frozenTicks > 0 ? "#4CC9F0" : (model.alive ? "#2ECC71" : "#E74C3C")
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
                                              : ("PID " + model.pid
                                                 + (model.frozenTicks > 0 ? " • FROZEN"
                                                    : (model.shieldTicks > 0 ? " • SHIELD"
                                                       : (model.wideTicks > 0 ? " • WIDE"
                                                          : (model.code === root.dangerCode ? " • AT RISK" : " • " + model.status)))))
                                        color: (!model.eliminated && model.frozenTicks > 0)
                                               ? "#4CC9F0"
                                               : ((!model.eliminated && model.code === root.dangerCode) ? "#FF6B6B" : "#8A93A5")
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
                        text: "Space Pause  •  R Reset  •  +/- Speed  •  Esc Lobby  •  Q Quit"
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
