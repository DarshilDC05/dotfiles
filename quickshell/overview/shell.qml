//@ pragma UseQApplication
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

ShellRoot {
    id: root

    property bool open: false
    property var colours: ({ primary: "a9cae8", surface: "111318", onSurface: "e2e2e9", outline: "8e9099" })

    function col(name: string): color {
        return "#" + (colours[name] ?? "888888");
    }

    function toggle(): void {
        if (!open) {
            Hyprland.refreshMonitors();
            Hyprland.refreshWorkspaces();
            Hyprland.refreshToplevels();
        }
        open = !open;
    }

    function dispatch(cmd: string): void {
        Hyprland.dispatch(cmd);
    }

    FileView {
        path: Quickshell.env("HOME") + "/.local/state/caelestia/scheme.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                root.colours = JSON.parse(text()).colours;
            } catch (e) {}
        }
    }

    GlobalShortcut {
        appid: "overview"
        name: "toggle"
        description: "Toggle the workspace overview"
        onPressed: root.toggle()
    }

    IpcHandler {
        target: "overview"
        function toggle(): void { root.toggle(); }
    }

    Switcher {
        id: switcher

        colours: root.colours
    }

    IpcHandler {
        target: "switcher"
        function next(): void { switcher.step(1); }
        function prev(): void { switcher.step(-1); }
        function commit(): void { switcher.commit(); }
        function cancel(): void { switcher.close(); }
    }

    property string barMode: "top"

    FileView {
        path: Quickshell.env("HOME") + "/.config/caelestia/bar-mode"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.barMode = text().trim() || "top"
        onLoadFailed: root.barMode = "top"
    }

    // Waybar is non-exclusive (so its position doesn't depend on startup order);
    // reserve the rest of its height here, on top of Caelestia's 10px frame.
    Variants {
        model: root.barMode === "top" ? Quickshell.screens.filter(s => s.name === "HDMI-A-1") : []

        PanelWindow {
            required property ShellScreen modelData

            screen: modelData
            WlrLayershell.namespace: "waybar-reserve"
            anchors.top: true
            exclusiveZone: 24
            implicitWidth: 1
            implicitHeight: 1
            color: "transparent"
            mask: Region {}
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win

            required property ShellScreen modelData
            readonly property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
            readonly property real monScale: monitor?.scale ?? 1
            readonly property real monW: (monitor?.width ?? 1920) / monScale
            readonly property real monH: (monitor?.height ?? 1080) / monScale

            readonly property var workspaces: {
                const all = Hyprland.workspaces.values.filter(w => w.id > 0);
                const mine = all.filter(w => w.monitor === win.monitor).sort((a, b) => a.id - b.id);
                const nextId = all.reduce((m, w) => Math.max(m, w.id), 0) + 1;
                return [...mine.map(w => ({ id: w.id, ws: w })), { id: nextId, ws: null }];
            }

            screen: modelData
            visible: root.open
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "overview"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            anchors { top: true; bottom: true; left: true; right: true }

            Rectangle {
                anchors.fill: parent
                color: Qt.alpha(root.col("surface"), 0.94)

                focus: true
                Keys.onEscapePressed: root.open = false

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.open = false
                }

                Grid {
                    id: grid

                    readonly property int count: win.workspaces.length
                    readonly property real cardW: Math.min(win.width * 0.38,(win.width * 0.9 - spacing * (columns - 1)) / columns)
                    readonly property real s: cardW / win.monW

                    anchors.centerIn: parent
                    columns: Math.min(count, 4)
                    spacing: 24

                    Repeater {
                        model: win.workspaces

                        Rectangle {
                            id: card

                            required property var modelData
                            readonly property bool isActive: win.monitor?.activeWorkspace?.id === modelData.id
                            property bool dropHover: false
                            property bool dragging: false

                            width: grid.cardW
                            height: win.monH * grid.s
                            radius: 14
                            z: dragging ? 50 : 0
                            color: Qt.alpha(root.col("onSurface"), 0.06)
                            border.width: isActive || dropHover ? 3 : 1
                            border.color: isActive || dropHover ? root.col("primary") : Qt.alpha(root.col("outline"), 0.5)

                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    root.dispatch(`hl.dsp.focus({ workspace = ${card.modelData.id} })`);
                                    root.open = false;
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: !card.modelData.ws
                                text: "+"
                                font.pixelSize: 40
                                color: Qt.alpha(root.col("onSurface"), 0.5)
                            }

                            Text {
                                anchors { left: parent.left; bottom: parent.bottom; margins: 8 }
                                visible: !!card.modelData.ws
                                text: card.modelData.id
                                font.pixelSize: 14
                                font.bold: true
                                color: root.col("onSurface")
                                z: 10
                            }

                            DropArea {
                                anchors.fill: parent
                                keys: ["overview-window"]
                                onEntered: card.dropHover = true
                                onExited: card.dropHover = false
                                onDropped: drop => {
                                    card.dropHover = false;
                                    root.dispatch(`hl.dsp.window.move({ workspace = ${card.modelData.id}, window = "address:0x${drop.source.address}", follow = false })`);
                                    Hyprland.refreshToplevels();
                                    Hyprland.refreshWorkspaces();
                                }
                            }

                            Repeater {
                                model: card.modelData.ws?.toplevels.values ?? []

                                Item {
                                    id: winItem

                                    required property HyprlandToplevel modelData
                                    readonly property var ipc: modelData.lastIpcObject
                                    readonly property string address: modelData.address
                                    readonly property real homeX: ((ipc.at?.[0] ?? 0) - (win.monitor?.x ?? 0)) * grid.s
                                    readonly property real homeY: ((ipc.at?.[1] ?? 0) - (win.monitor?.y ?? 0)) * grid.s

                                    x: homeX
                                    y: homeY
                                    z: mouse.drag.active ? 100 : (ipc.floating ? 2 : 1)
                                    width: Math.max(8, (ipc.size?.[0] ?? 100) * grid.s)
                                    height: Math.max(8, (ipc.size?.[1] ?? 100) * grid.s)

                                    Drag.active: mouse.drag.active
                                    Drag.onActiveChanged: card.dragging = Drag.active
                                    Drag.keys: ["overview-window"]
                                    Drag.source: winItem
                                    Drag.hotSpot.x: width / 2
                                    Drag.hotSpot.y: height / 2

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 6
                                        color: Qt.alpha(root.col("onSurface"), 0.12)
                                        border.width: mouse.containsMouse ? 2 : 0
                                        border.color: root.col("primary")
                                        clip: true

                                        ScreencopyView {
                                            anchors.fill: parent
                                            anchors.margins: parent.border.width
                                            captureSource: root.open ? winItem.modelData.wayland : null
                                            live: true
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            width: parent.width - 8
                                            horizontalAlignment: Text.AlignHCenter
                                            elide: Text.ElideRight
                                            visible: parent.width > 40
                                            text: winItem.ipc.class ?? ""
                                            font.pixelSize: 11
                                            color: root.col("onSurface")
                                            opacity: 0.6
                                            z: -1
                                        }
                                    }

                                    MouseArea {
                                        id: mouse

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        drag.target: winItem
                                        onReleased: {
                                            if (drag.active || winItem.Drag.target)
                                                winItem.Drag.drop();
                                            winItem.x = Qt.binding(() => winItem.homeX);
                                            winItem.y = Qt.binding(() => winItem.homeY);
                                        }
                                        onClicked: {
                                            root.dispatch(`hl.dsp.focus({ window = "address:0x${winItem.address}" })`);
                                            root.open = false;
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
