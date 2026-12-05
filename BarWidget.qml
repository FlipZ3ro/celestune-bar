import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "Model.js" as Model
import "Strings.js" as Strings

BarWidget {
  id: root
  moduleName: "celestune-bar"

  readonly property var mediaService: bar?.shell?.firstPartyServiceFor("omarchy.media")
  readonly property var activePlayer: mediaService ? mediaService.activePlayer : null
  readonly property var weatherPanel: weatherLoader.item
  readonly property bool hasMedia: activePlayer !== null
    && ((activePlayer.trackTitle || "") !== "" || (activePlayer.trackArtist || "") !== "")
  readonly property string mediaTitle: hasMedia ? (activePlayer.trackTitle || "Unknown track") : ""
  readonly property string playIcon: activePlayer && activePlayer.isPlaying ? "󰏤" : "󰐊"
  readonly property string weatherIcon: weatherPanel && weatherPanel.label !== ""
    ? weatherPanel.label : "󰖐"
  readonly property string weatherTemp: weatherPanel && weatherPanel.reportTempNum !== ""
    ? weatherPanel.reportTempNum + weatherPanel.tempUnit : ""

  property bool opened: false
  property date now: new Date()
  property bool popoutSwitchClosing: false

  property var eventDoc: null
  property bool eventVersionMismatch: false
  readonly property var hiddenCalendars: {
    var stored = setting("hiddenCalendars", [])
    return Array.isArray(stored) ? stored : []
  }
  readonly property var visibleEvents: Model.visibleEvents(eventDoc ? eventDoc.events : [], hiddenCalendars, {
    hideWorkingLocation: setting("showWorkingLocation", false) !== true,
    hideDeclined: setting("hideDeclined", false) === true
  })
  readonly property var recentlyFired: reminders.recentlyFired

  function applyEvents(raw) {
    var read = Model.parseEventsDocument(raw)
    root.eventDoc = read.doc
    root.eventVersionMismatch = read.mismatch
  }

  function primaryWidget() {
    var widgets = bar && typeof bar.moduleWidgets === "function" ? bar.moduleWidgets(moduleName) : []
    return widgets.length > 0 && widgets[0] ? widgets[0] : root
  }

  function canSnooze(event, nowMs) {
    return reminders.canSnooze(event, nowMs)
  }

  function snooze(event, minutes) {
    var primary = primaryWidget()
    if (primary !== root && primary.snooze) primary.snooze(event, minutes)
    else reminders.snooze(event, minutes)
  }

  function open() { opened = true }
  function close() { opened = false }
  function togglePanel() { opened = !opened }
  function closeForPopoutSwitch() {
    popoutSwitchClosing = true
    close()
    Qt.callLater(function() { root.popoutSwitchClosing = false })
  }

  function mediaAction(action) {
    if (!mediaService) return
    var key = activePlayer ? mediaService.playerKey(activePlayer) : ""
    mediaService.runAction(action, false, key)
  }

  function refreshWeather() {
    if (weatherPanel && weatherPanel.refresh) weatherPanel.refresh()
  }

  function shortText(value, limit) {
    var text = String(value || "")
    return text.length > limit ? text.slice(0, limit - 1) + "…" : text
  }

  function barLabel() {
    var day = Qt.formatDateTime(now, "dddd, d MMMM")
    var time = Qt.formatDateTime(now, "h:mm:ss AP")
    var weather = weatherIcon + (weatherTemp !== "" ? " " + weatherTemp : "")
    if (vertical) return weatherIcon
    return day + "  ·  " + time + "  ·  " + weather
  }

  function injectWeather() {
    var target = weatherLoader.item
    if (!target) return
    if ("bar" in target) target.bar = root.bar
    // Omarchy weather defaults to Fahrenheit for en_US; force metric (°C).
    // Override via shell.json: { "id": "celestune-bar", "unit": "imperial" }
    if ("settings" in target) target.settings = ({ unit: setting("unit", "metric") })
    if ("anchorItem" in target) target.anchorItem = pill
    if ("hostWidget" in target) target.hostWidget = root
  }

  onBarChanged: injectWeather()

  FileView {
    id: eventsFile
    path: (Quickshell.env("HOME") || "") + "/.local/state/omarchy/calendar-events.json"
    watchChanges: true
    printErrors: false
    onLoaded: root.applyEvents(text())
    onLoadFailed: root.applyEvents("")
    onFileChanged: reload()
  }

  Reminders {
    id: reminders
    events: root.visibleEvents
    enabled: root.setting("reminders", true) !== false
    details: root.setting("reminderDetails", false) === true
    language: Strings.resolveLanguage(root.setting("language", "auto"), Qt.locale().name)
    timeFormat: String(root.setting("eventTimeFormat", "HH:mm") || "HH:mm")
    isLeader: function() { return root.primaryWidget() === root }
  }

  IpcHandler {
    target: "celestune-bar"

    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.togglePanel() }
  }

  Timer {
    interval: 1000
    repeat: true
    running: true
    triggeredOnStart: true
    onTriggered: root.now = new Date()
  }

  Loader {
    id: weatherLoader
    active: true
    asynchronous: false
    visible: false
    source: Util.fileUrl(Quickshell.env("OMARCHY_PATH") + "/shell/plugins/panels/weather/Panel.qml")
    onLoaded: {
      root.injectWeather()
      Qt.callLater(root.injectWeather)
    }
  }

  visible: true
  implicitWidth: pill.implicitWidth
  implicitHeight: pill.implicitHeight

  WidgetButton {
    id: pill
    anchors.fill: parent
    bar: root.bar
    text: root.barLabel()
    active: root.opened
    horizontalMargin: 7
    tooltipText: "Dashboard\nKlik: buka · Tengah: play/pause · Kanan: refresh cuaca"

    onPressed: function(button) {
      if (button === Qt.MiddleButton) root.mediaAction("playPause")
      else if (button === Qt.RightButton) root.refreshWeather()
      else root.togglePanel()
    }

    onWheelMoved: function(delta) {
      root.mediaAction(delta > 0 ? "previous" : "next")
    }
  }

  // PopupCard's focus grab treats the whole bar window as an allowed surface,
  // so a click on another bar widget is not considered an outside click.
  // Observe the bar's registered click targets and dismiss this dashboard when
  // any target other than our own pill is pressed.
  Repeater {
    model: root.bar ? root.bar.clickTargets : []

    delegate: Item {
      id: barClickObserver
      required property var modelData

      width: 0
      height: 0
      visible: false

      Connections {
        target: barClickObserver.modelData
        ignoreUnknownSignals: true

        function onPressed(button) {
          if (root.opened && barClickObserver.modelData !== pill) root.close()
        }
      }
    }
  }

  Connections {
    target: root.bar
    ignoreUnknownSignals: true

    function onActivePopoutChanged() {
      if (root.opened && root.bar && root.bar.activePopout
          && root.bar.activePopout !== root) root.close()
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.opened
    centerOnBar: true
    contentWidth: popup.fittedContentWidth(dashboard.implicitWidth)
    contentHeight: popup.fittedContentHeight(dashboard.implicitHeight)

    Dashboard {
      id: dashboard
      anchors.fill: parent
      bar: root.bar
      hostWidget: root
      weather: root.weatherPanel
      mediaService: root.mediaService
      now: root.now
    }
  }
}
