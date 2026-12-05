import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BorderSurface {
  id: root

  required property var session

  color: Style.normalFillFor(session.contentForeground, Commons.Color.accent)
  borderSpec: Border.controlSpec("normal", session.contentForeground, Commons.Color.accent)
  radius: Style.cornerRadius * 1.35

  Behavior on opacity {
    NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic }
  }

  Column {
    anchors.fill: parent
    anchors.margins: Style.space(14)
    spacing: Style.space(12)

    FormHeader {
      id: formHeader
      visible: root.session.formOpen && formLoader.item !== null
      width: parent.width
      foreground: root.session.contentForeground
      fontFamily: root.session.contentFontFamily
      language: root.session.language
      isEditing: formLoader.item ? formLoader.item.isEditing : false
      busy: root.session.writeBusy
      errorText: root.session.writeError
      onSaveRequested: if (formLoader.item) formLoader.item.submit()
      onCancelRequested: root.session.closeForm()
    }

    Flickable {
      width: parent.width
      height: parent.height - (formHeader.visible ? formHeader.height + parent.spacing : 0)
      contentWidth: width
      contentHeight: inspectorContent.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: inspectorContent
        width: parent.width
        spacing: Style.space(12)

        Loader {
          id: detailsLoader
          active: root.session.detailsOpen && !root.session.formOpen && root.session.selectedItem !== null
          visible: active
          width: parent.width

          sourceComponent: EventDetails {
            item: root.session.selectedItem || ({})
            whenText: root.session.whenText(root.session.selectedItem)
            nowMs: root.session.nowMs
            editable: root.session.isEditable(root.session.selectedItem)
            deletable: root.session.isEditable(root.session.selectedItem)
            busy: root.session.writeBusy
            snoozable: root.session.selectedSnoozable
            snoozeText: root.session.snoozeText
            foreground: root.session.contentForeground
            fontFamily: root.session.contentFontFamily
            language: root.session.language
            onCloseRequested: root.session.detailsOpen = false
            onEditRequested: root.session.editEvent(root.session.selectedItem)
            onDeleteRequested: root.session.deleteEvent(root.session.selectedItem)
            onJoinRequested: root.session.joinItem(root.session.selectedItem)
            onSnoozeRequested: root.session.snooze(root.session.selectedItem)
            onLinkOpened: function(url) { root.session.openExternally(url) }
            onLinkCopied: function(url) { root.session.copyLink(url) }
          }
        }

        Loader {
          id: formLoader
          active: root.session.formOpen && root.session.formInitial !== null
          visible: active
          width: parent.width

          sourceComponent: EventForm {
            width: inspectorContent.width
            foreground: root.session.contentForeground
            fontFamily: root.session.contentFontFamily
            language: root.session.language
            timeFormat: root.session.eventTimeFormat
            weekStart: root.session.weekStart
            calendars: root.session.writableCalendars
            guestSuggestions: (root.session.eventDoc && root.session.eventDoc.guestSuggestions) || []
            initialForm: root.session.formInitial
            busy: root.session.writeBusy
            onSubmitted: function(form) { root.session.saveForm(form) }
            onCanceled: root.session.closeForm()
          }
        }
      }
    }
  }
}
