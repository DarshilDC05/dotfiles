import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

// GNOME-style Alt+Tab: windows from all workspaces, most recently used first.
// Hyprland binds Alt+Tab / Alt+Shift+Tab to switcher:next / switcher:prev and
// the Alt release to switcher:commit.
Scope {
    id: root

    required property var colours

    property bool active: false
    property bool shown: false
    property var windows: []
    property int index: 0
    property int pendingSteps: 0

    function col(name: string): color {
        return "#" + (colours[name] ?? "888888");
    }

    function step(delta: int): void {
        if (!active) {
            active = true;
            windows = [];
            index = 0;
            pendingSteps = delta;
            clients.running = true;
            showTimer.restart();
            return;
        }
        if (windows.length === 0) {
            pendingSteps += delta;
            return;
        }
        index = (index + delta + windows.length) % windows.length;
    }

    function commit(): void {
        if (!active)
            return;
        const w = windows[index];
        if (w)
            Hyprland.dispatch(`hl.dsp.focus({ window = "address:${w.address}" })`);
        close();
    }

    function close(): void {
        active = false;
        shown = false;
        showTimer.stop();
        clients.running = false;
    }

    function toplevelFor(address: string): var {
        const plain = address.replace(/^0x/, "");
        return Hyprland.toplevels.values.find(t => t.address === plain) ?? null;
    }

    // Quick Alt+Tab taps switch without flashing the popup, like GNOME
    Timer {
        id: showTimer

        interval: 120
        onTriggered: root.shown = root.active
    }

    Process {
        id: clients

        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.active)
                    return;
                let list = [];
                try {
                    list = JSON.parse(text);
                } catch (e) {}
                list = list.filter(c => c.mapped && !c.hidden && c.workspace.id > 0)
                           .sort((a, b) => a.focusHistoryID - b.focusHistoryID);
                root.windows = list;
                if (list.length === 0) {
                    root.close();
                    return;
                }
                root.index = ((root.pendingSteps % list.length) + list.length) % list.length;
                // A single window: nothing to switch to
                if (list.length === 1)
                    root.index = 0;
            }
        }
    }

    GlobalShortcut {
        appid: "switcher"
        name: "next"
        description: "Switch to the next window"
        onPressed: root.step(1)
    }

    GlobalShortcut {
        appid: "switcher"
        name: "prev"
        description: "Switch to the previous window"
        onPressed: root.step(-1)
    }

    GlobalShortcut {
        appid: "switcher"
        name: "commit"
        description: "Focus the selected window (bound to Alt release)"
        onPressed: root.commit()
    }

    PanelWindow {
        id: win

        readonly property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

        screen: focusedScreen
        visible: root.shown && root.windows.length > 0
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "switcher"
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        anchors { top: true; bottom: true; left: true; right: true }

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: root.close()
            Keys.onReturnPressed: root.commit()
            Keys.onLeftPressed: root.step(-1)
            Keys.onRightPressed: root.step(1)
            Keys.onReleased: event => {
                if (event.key === Qt.Key_Alt)
                    root.commit();
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.close()
            }

            Rectangle {
                id: panel

                readonly property real thumbH: Math.min(180, win.height * 0.16)
                readonly property real maxW: win.width * 0.9

                anchors.centerIn: parent
                width: Math.min(row.implicitWidth + 32, maxW)
                height: row.implicitHeight + 32
                radius: 20
                color: root.col("surface")
                border.width: 1
                border.color: Qt.alpha(root.col("outline"), 0.4)

                Flickable {
                    id: flick

                    anchors.fill: parent
                    anchors.margins: 16
                    contentWidth: row.implicitWidth
                    contentHeight: row.implicitHeight
                    clip: true
                    interactive: false

                    Row {
                        id: row

                        spacing: 12

                        Repeater {
                            model: root.windows

                            Rectangle {
                                id: card

                                required property var modelData
                                required property int index
                                readonly property bool selected: index === root.index
                                readonly property var toplevel: root.toplevelFor(modelData.address)
                                readonly property real aspect: Math.max(0.5, Math.min(2.2, (modelData.size?.[0] ?? 16) / Math.max(1, modelData.size?.[1] ?? 9)))

                                width: panel.thumbH * aspect + 16
                                height: panel.thumbH + 44
                                radius: 14
                                color: selected ? Qt.alpha(root.col("primary"), 0.18) : "transparent"
                                border.width: selected ? 2 : 0
                                border.color: root.col("primary")

                                onSelectedChanged: {
                                    if (selected) {
                                        const left = x - flick.contentX;
                                        if (left < 0)
                                            flick.contentX = x;
                                        else if (left + width > flick.width)
                                            flick.contentX = x + width - flick.width;
                                    }
                                }

                                Rectangle {
                                    id: thumb

                                    anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 8 }
                                    width: parent.width - 16
                                    height: panel.thumbH
                                    radius: 8
                                    color: Qt.alpha(root.col("onSurface"), 0.08)
                                    clip: true

                                    // Windows on hidden workspaces aren't rendered, so they have no preview
                                    Text {
                                        anchors.centerIn: parent
                                        width: parent.width - 16
                                        horizontalAlignment: Text.AlignHCenter
                                        elide: Text.ElideRight
                                        visible: !preview.hasContent
                                        text: card.modelData.class
                                        color: root.col("onSurface")
                                        opacity: 0.6
                                        font.pixelSize: 16
                                        font.bold: true
                                    }

                                    ScreencopyView {
                                        id: preview

                                        anchors.fill: parent
                                        captureSource: root.shown ? card.toplevel?.wayland ?? null : null
                                        live: true
                                    }
                                }

                                Text {
                                    anchors { top: thumb.bottom; topMargin: 8; left: parent.left; right: parent.right; leftMargin: 8; rightMargin: 8 }
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: card.modelData.title || card.modelData.class
                                    color: root.col("onSurface")
                                    font.pixelSize: 13
                                }

                                Text {
                                    anchors { top: parent.top; right: parent.right; margins: 12 }
                                    text: card.modelData.workspace.name
                                    color: root.col("onSurface")
                                    opacity: 0.7
                                    font.pixelSize: 11
                                    font.bold: true
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onEntered: root.index = card.index
                                    onClicked: root.commit()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
