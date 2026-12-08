import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// IP camera -> virtual webcam. The bar icon lights up while a stream runs;
// the panel holds the camera address and the Start / Stop buttons.
//
// Streaming itself is done by ~/.local/bin/ipcam-webcam (ffmpeg into a
// v4l2loopback device), always called with an argument list, never a shell.
Panel {
  id: root
  moduleName: "asus.ipcam"
  ipcTarget: "asus.ipcam"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property string helper: (Quickshell.env("HOME") || "") + "/.local/bin/ipcam-webcam"
  readonly property color foreground: bar ? bar.foreground : Commons.Color.popups.text
  readonly property color dim: Qt.darker(foreground, 1.5)
  readonly property color urgent: bar ? bar.urgent : Commons.Color.urgent
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

  // Saved in shell.json under this widget's entry.
  property string preset: setting("preset", "hikvision")
  property string ip: setting("ip", Model.DEFAULT_IP)
  property string port: setting("port", "554")
  property string user: setting("user", "admin")
  property string password: setting("password", "")
  property string customUrl: setting("url", "")

  property bool running: false
  property bool busy: false
  property string busyText: ""
  property string device: ""
  property string deviceName: ""
  property string errorText: ""

  readonly property string streamUrl: Model.buildUrl({
    preset: root.preset, ip: root.ip, port: root.port, user: root.user,
    password: root.password, url: root.customUrl, path: Model.presetPath(root.preset)
  })
  readonly property bool canStart: !busy && !running && Model.validUrl(streamUrl)

  readonly property var presetOptions: [
    { value: "hikvision", label: strings.t("brand.hikvision") },
    { value: "hikvisionSub", label: strings.t("brand.hikvisionSub") },
    { value: "dahua", label: strings.t("brand.dahua") },
    { value: "custom", label: strings.t("brand.custom") }
  ]

  function save() {
    var entry = { id: root.moduleName }
    for (var k in root.settings) if (k !== "id") entry[k] = root.settings[k]
    entry.preset = root.preset
    entry.ip = root.ip
    entry.port = root.port
    entry.user = root.user
    entry.password = root.password
    entry.url = root.customUrl
    root.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
      root.bar.shell.updateEntryInline(root.moduleName, entry)
  }

  function runHelper(args, label) {
    if (proc.running) return
    root.busy = true
    root.busyText = label
    root.errorText = ""
    proc.command = [root.helper].concat(args)
    proc.running = true
  }

  function start() {
    if (!root.canStart) return
    root.save()
    runHelper(["start", root.streamUrl], strings.t("status.starting"))
  }

  function stop() { runHelper(["stop"], strings.t("status.stopping")) }

  function refreshStatus() {
    if (!proc.running && !statusProc.running) statusProc.running = true
  }

  function applyStatus(text, showError) {
    var s = Model.parseStatus(text)
    root.running = s.running
    root.device = s.device
    root.deviceName = s.name
    if (showError) root.errorText = s.running ? "" : s.error
  }

  onOpenedChanged: if (opened) refreshStatus()
  Component.onCompleted: refreshStatus()

  Process {
    id: proc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applyStatus(text, true)
    }
    onExited: { root.busy = false; root.busyText = "" }
  }

  Process {
    id: statusProc
    command: [root.helper, "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applyStatus(text, root.running)
    }
  }

  // Only while streaming: notices a stream that died on its own.
  Timer {
    interval: 5000
    repeat: true
    running: root.running && !root.busy
    onTriggered: root.refreshStatus()
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.running ? "\u{F07AE}" : "\u{F185F}"
    active: root.running
    tooltipText: root.running ? strings.t("tooltip.running") : strings.t("tooltip.idle")
    onPressed: function(b) {
      if (b === Qt.RightButton) { if (root.running) root.stop(); else root.start() }
      else root.toggle()
    }
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: root.dim
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall
    font.letterSpacing: 1
  }

  component Field: TextField {
    Layout.fillWidth: true
    foreground: root.foreground
    font.family: root.fontFamily
    enabled: !root.running && !root.busy
    Keys.onEscapePressed: function(event) { keyCatcherFocus(); event.accepted = true }
  }

  function keyCatcherFocus() { if (panel.loadedContent) panel.loadedContent.forceActiveFocus() }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(360))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      implicitHeight: column.implicitHeight
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onActivateRequested: { if (root.running) root.stop(); else root.start() }

      ColumnLayout {
        id: column
        width: parent.width
        spacing: Style.space(8)

        // ---- Header: title and status.
        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(8)

          Text {
            textFormat: Text.PlainText
            text: root.running ? "\u{F07AE}" : "\u{F185F}"
            color: root.running ? root.urgent : root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.title
          }
          ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
              textFormat: Text.PlainText
              text: strings.t("title")
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.subtitle
              font.bold: true
            }
            Text {
              textFormat: Text.PlainText
              Layout.fillWidth: true
              elide: Text.ElideRight
              text: root.busy ? root.busyText
                : root.running ? strings.t("status.running").arg(root.device)
                : strings.t("status.stopped")
              color: root.running ? root.urgent : root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
            }
          }
        }

        PanelSeparator { Layout.fillWidth: true }

        // ---- Camera address.
        Label { text: strings.t("brand") }
        Dropdown {
          Layout.fillWidth: true
          showLabel: false
          options: root.presetOptions
          value: root.preset
          foreground: root.foreground
          fontFamily: root.fontFamily
          enabled: !root.running && !root.busy
          onChanged: function(v) { root.preset = v; root.save() }
        }

        GridLayout {
          visible: root.preset !== "custom"
          Layout.fillWidth: true
          columns: 2
          columnSpacing: Style.space(8)
          rowSpacing: Style.space(4)

          Label { text: strings.t("ip"); Layout.fillWidth: true }
          Label { text: strings.t("port"); Layout.preferredWidth: Style.space(70) }
          Field {
            text: root.ip
            placeholderText: Model.DEFAULT_IP
            onTextChanged: root.ip = text
            onEditingFinished: root.save()
            onAccepted: root.start()
          }
          Field {
            Layout.fillWidth: false
            Layout.preferredWidth: Style.space(70)
            text: root.port
            inputMethodHints: Qt.ImhDigitsOnly
            onTextChanged: root.port = text
            onEditingFinished: root.save()
            onAccepted: root.start()
          }

          Label { text: strings.t("user"); Layout.fillWidth: true }
          Label { text: strings.t("password"); Layout.fillWidth: true }
          Field {
            text: root.user
            onTextChanged: root.user = text
            onEditingFinished: root.save()
            onAccepted: root.start()
          }
          Field {
            text: root.password
            password: true
            onTextChanged: root.password = text
            onEditingFinished: root.save()
            onAccepted: root.start()
          }
        }

        ColumnLayout {
          visible: root.preset === "custom"
          Layout.fillWidth: true
          spacing: Style.space(4)
          Label { text: strings.t("url") }
          Field {
            text: root.customUrl
            placeholderText: "rtsp://user:pass@192.168.1.64:554/stream"
            onTextChanged: root.customUrl = text
            onEditingFinished: root.save()
            onAccepted: root.start()
          }
        }

        // The address that will be used, password hidden.
        Text {
          textFormat: Text.PlainText
          Layout.fillWidth: true
          visible: root.streamUrl !== ""
          text: Model.maskedUrl(root.streamUrl)
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          wrapMode: Text.WrapAnywhere
        }

        Text {
          textFormat: Text.PlainText
          Layout.fillWidth: true
          visible: root.errorText !== ""
          text: root.errorText
          color: root.urgent
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
          wrapMode: Text.Wrap
        }

        // ---- Start / Stop.
        RowLayout {
          Layout.fillWidth: true
          Layout.topMargin: Style.space(4)
          spacing: Style.space(8)

          Button {
            Layout.fillWidth: true
            text: strings.t("start")
            iconText: "\u{F040A}"
            bordered: true
            enabled: root.canStart
            opacity: enabled ? 1 : 0.4
            foreground: root.foreground
            fontFamily: root.fontFamily
            onClicked: root.start()
          }
          Button {
            Layout.fillWidth: true
            text: strings.t("stop")
            iconText: "\u{F04DB}"
            bordered: true
            enabled: root.running && !root.busy
            opacity: enabled ? 1 : 0.4
            foreground: root.foreground
            fontFamily: root.fontFamily
            onClicked: root.stop()
          }
        }

        Text {
          textFormat: Text.PlainText
          Layout.fillWidth: true
          text: strings.t("hint").arg(root.deviceName !== "" ? root.deviceName : "OBS Virtual Camera")
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          wrapMode: Text.Wrap
        }
      }
    }
  }
}
