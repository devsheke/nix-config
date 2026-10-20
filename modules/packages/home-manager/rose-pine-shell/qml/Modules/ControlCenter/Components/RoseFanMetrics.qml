import QtQuick
import Quickshell.Io

Item {
    id: root
    property bool live: false
    property var command: ["@fanMetricsPython@", "@fanMetricsScript@"]
    property var fans: []
    property string status: "Loading…"
    visible: false
    function refresh() {
        if (!live || sample.running) return;
        sample.running = true;
        watchdog.restart();
    }
    onLiveChanged: {
        if (live) {
            fans = [];
            status = "Loading…";
            refresh();
        } else {
            watchdog.stop();
            sample.running = false;
        }
    }
    Component.onCompleted: refresh()
    Timer { interval: 2000; repeat: true; running: root.live; onTriggered: root.refresh() }
    Timer {
        id: watchdog
        interval: 1500
        onTriggered: {
            root.fans = [];
            root.status = "Fan monitoring timed out";
            sample.timedOut = true;
            sample.running = false;
        }
    }
    Process {
        id: sample
        property bool timedOut: false
        command: root.command
        stdout: StdioCollector { id: output }
        onStarted: timedOut = false
        onExited: (exitCode, exitStatus) => {
            watchdog.stop();
            if (!root.live || timedOut) return;
            try {
                const result = JSON.parse(output.text);
                root.fans = exitCode === 0 ? result.fans : [];
                root.status = root.fans.length ? "" : result.message || "Fan monitoring unavailable";
            } catch (error) {
                root.fans = [];
                root.status = "Fan monitoring unavailable";
            }
        }
    }
}
