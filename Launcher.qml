import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "FolderModel.js" as FolderModel

Item {
  id: root

  property string omarchyPath: Quickshell.env("OMARCHY_PATH")
  property var shell: null
  property var manifest: null

  property bool opened: false
  property string filterText: ""
  property int selectedFolderIndex: -1
  property int selectedAppIndex: -1
  property var folders: []
  property var frequentApps: []
  property var allApps: []
  property var filteredApps: []
  property bool showingFiltered: false

  readonly property var appLibrary: root.shell ? root.shell.appLibrary : null

  // Colors from theme
  property color background: Util.alpha(Commons.Color.menu.background, 0.92)
  property color foreground: Commons.Color.menu.text
  property color border: Commons.Color.menu.border
  property color scrim: Commons.Color.menu.scrim
  property color selectedBackground: Commons.Color.menu.selectedBackground
  property color selectedText: Commons.Color.menu.selectedText
  property color folderBackground: Util.alpha(Commons.Color.menu.text, 0.06)
  readonly property int cornerRadius: Style.cornerRadius

  // Layout
  property int contentMargin: Style.spacing.panelPadding
  property int headerHeight: Math.max(Style.space(48), Style.font.title + Style.spacing.controlPaddingY * 2)
  property int searchHeight: Math.max(Style.space(40), Style.font.body + Style.spacing.controlPaddingY * 2)
  property int frequentIconSize: Math.round(48 * Style.fontScale)
  property int folderIconSize: Math.round(24 * Style.fontScale)
  property int folderColumns: 4
  property int folderWidth: Style.space(180)
  property int folderHeight: Style.space(140)
  property int folderSpacing: Style.spacing.lg
  property int cardWidth: Math.min(folderColumns * folderWidth + (folderColumns - 1) * folderSpacing + contentMargin * 2, panel.width - Style.gapsOut * 2)
  property int cardHeight: Math.min(panel.height - Style.gapsOut * 2, Style.space(700))

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // Config file for folders and frequent apps
  property string configPath: Quickshell.env("HOME") + "/.config/omarchy/app-launcher.json"
  property var config: ({
    "frequent": [],
    "folders": [
      { "name": "INTERNET", "icon": "󰖟", "apps": [] },
      { "name": "SOCIAL", "icon": "󰭹", "apps": [] },
      { "name": "AI", "icon": "󰧑", "apps": [] },
      { "name": "OFFICE", "icon": "󰈙", "apps": [] },
      { "name": "CREATIVE", "icon": "󰏘", "apps": [] },
      { "name": "MEDIA", "icon": "󰎁", "apps": [] },
      { "name": "GAMES", "icon": "󰊗", "apps": [] },
      { "name": "DEVELOPER", "icon": "󰅩", "apps": [] },
      { "name": "SYSTEM", "icon": "󰒓", "apps": [] },
      { "name": "UTILITIES", "icon": "󰑣", "apps": [] },
      { "name": "SURVIVAL KIT", "icon": "󰣇", "apps": [] }
    ]
  })

  FileView {
    id: configFile
    path: root.configPath
    onLoaded: function() {
      try {
        var parsed = JSON.parse(configFile.text())
        if (parsed.folders) root.config = parsed
        root.rebuildFolders()
      } catch (e) {
        root.rebuildFolders()
      }
    }
    onFailed: function() {
      root.rebuildFolders()
    }
  }

  Component.onCompleted: {
    configFile.reload()
  }

  function open(payloadJson) {
    root.filterText = ""
    root.selectedFolderIndex = -1
    root.selectedAppIndex = -1
    root.showingFiltered = false
    root.rebuildFolders()
    root.opened = true
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  function dismiss() {
    root.opened = false
    if (root.shell && typeof root.shell.hide === "function")
      root.shell.hide((root.manifest && root.manifest.id) || "ex8.app-launcher")
  }

  function toggle() {
    if (root.opened) root.dismiss()
    else root.open("{}")
  }

  function rebuildFolders() {
    if (!root.appLibrary) return
    var entries = root.appLibrary.sortedEntries("")
    root.allApps = entries.map(function(row) { return row.entry })

    // Auto-categorize apps based on categories from desktop files
    var folderData = FolderModel.categorizeApps(root.allApps, root.config.folders, root.appLibrary)
    root.folders = folderData.folders

    // Build frequent apps list (most used or configured)
    if (root.config.frequent && root.config.frequent.length > 0) {
      root.frequentApps = root.config.frequent.map(function(id) {
        return root.allApps.find(function(app) { return app.id === id })
      }).filter(function(app) { return !!app })
    } else {
      // Default: take first 7 apps
      root.frequentApps = root.allApps.slice(0, 7)
    }
  }

  function setFilter(text) {
    root.filterText = text
    if (text.length > 0) {
      root.showingFiltered = true
      var entries = root.appLibrary ? root.appLibrary.sortedEntries(text) : []
      root.filteredApps = entries.map(function(row) { return row.entry })
      root.selectedAppIndex = root.filteredApps.length > 0 ? 0 : -1
    } else {
      root.showingFiltered = false
      root.filteredApps = []
      root.selectedAppIndex = -1
    }
  }

  function launchApp(app) {
    if (!app || !root.appLibrary) return
    root.dismiss()
    root.appLibrary.launch(app.id, root.appLibrary.entryName(app))
  }

  Connections {
    target: root.appLibrary
    function onAppsChanged() {
      if (root.opened) root.rebuildFolders()
    }
  }

  OverlayWindow {
    id: panel
    shown: root.opened
    WlrLayershell.namespace: "ex8-app-launcher"

    Rectangle {
      anchors.fill: parent
      color: root.scrim
      opacity: root.opened ? 1 : 0

      Behavior on opacity {
        NumberAnimation { duration: Style.duration(150); easing.type: Easing.OutCubic }
      }
    }

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: root.dismiss()
    }

    Item {
      id: keyCatcher
      anchors.fill: parent
      focus: true

      Keys.priority: Keys.BeforeItem
      Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) {
          if (root.filterText) root.setFilter("")
          else root.dismiss()
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
          if (root.showingFiltered && root.selectedAppIndex >= 0 && root.selectedAppIndex < root.filteredApps.length) {
            root.launchApp(root.filteredApps[root.selectedAppIndex])
          }
        } else if (event.key === Qt.Key_Down) {
          if (root.showingFiltered && root.filteredApps.length > 0) {
            root.selectedAppIndex = Math.min(root.selectedAppIndex + 1, root.filteredApps.length - 1)
          }
        } else if (event.key === Qt.Key_Up) {
          if (root.showingFiltered && root.filteredApps.length > 0) {
            root.selectedAppIndex = Math.max(root.selectedAppIndex - 1, 0)
          }
        } else if (Util.editsFilter(event, root.filterText)) {
          root.setFilter(Util.editedFilter(event, root.filterText))
        } else if (event.text && event.text.length === 1 && event.text.charCodeAt(0) >= 32 && event.text.charCodeAt(0) !== 127) {
          root.setFilter(root.filterText + event.text)
        } else {
          return
        }
        event.accepted = true
      }
    }

    BorderSurface {
      id: card
      width: root.cardWidth
      height: root.cardHeight
      anchors.centerIn: parent
      radius: root.cornerRadius
      color: root.background
      borderSpec: Border.surfaceSpec("menu", "border", root.border, Math.max(1, Style.space(2)))
      padding: root.contentMargin

      opacity: root.opened ? 1 : 0
      scale: root.opened ? 1 : 0.97

      Behavior on opacity {
        NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic }
      }
      Behavior on scale {
        NumberAnimation { duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
      }

      Column {
        anchors.fill: parent
        anchors.margins: root.contentMargin
        spacing: Style.spacing.lg

        // Header: APPS title
        Text {
          textFormat: Text.PlainText
          text: strings.t("title")
          color: root.foreground
          font.family: Style.font.menuFamily
          font.pixelSize: Style.font.title
          font.bold: true
        }

        // Search bar
        Rectangle {
          width: parent.width
          height: root.searchHeight
          radius: root.cornerRadius
          color: root.folderBackground

          Row {
            anchors.fill: parent
            anchors.leftMargin: Style.spacing.controlPaddingX
            anchors.rightMargin: Style.spacing.controlPaddingX
            spacing: Style.spacing.sm

            Text {
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: "󰍉"
              color: root.foreground
              opacity: 0.5
              font.family: Style.font.family
              font.pixelSize: Style.font.body
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: root.filterText || strings.t("search")
              color: root.foreground
              opacity: root.filterText ? 1 : 0.5
              font.family: Style.font.menuFamily
              font.pixelSize: Style.font.body
            }

            // Blinking cursor
            Rectangle {
              anchors.verticalCenter: parent.verticalCenter
              width: 2
              height: Style.font.body
              color: Commons.Color.accent
              visible: root.filterText.length === 0

              SequentialAnimation on opacity {
                loops: Animation.Infinite
                running: root.opened && root.filterText.length === 0
                NumberAnimation { to: 0; duration: 500 }
                NumberAnimation { to: 1; duration: 500 }
              }
            }
          }
        }

        // Filtered results view (shown when typing)
        ListView {
          id: filteredList
          width: parent.width
          height: parent.height - root.headerHeight - root.searchHeight - Style.spacing.lg * 3
          visible: root.showingFiltered
          clip: true
          model: root.filteredApps
          spacing: Style.spacing.xs

          delegate: Rectangle {
            width: filteredList.width
            height: Style.space(48)
            radius: root.cornerRadius
            color: index === root.selectedAppIndex ? root.selectedBackground : "transparent"

            Row {
              anchors.fill: parent
              anchors.leftMargin: Style.spacing.controlPaddingX
              spacing: Style.spacing.md

              Image {
                anchors.verticalCenter: parent.verticalCenter
                width: 32
                height: 32
                source: root.appLibrary ? root.appLibrary.iconSource(modelData.icon || modelData.id) : ""
                sourceSize: Qt.size(32, 32)
                smooth: true
              }

              Text {
                anchors.verticalCenter: parent.verticalCenter
                textFormat: Text.PlainText
                text: root.appLibrary ? root.appLibrary.entryName(modelData) : modelData.id
                color: index === root.selectedAppIndex ? root.selectedText : root.foreground
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.body
              }
            }

            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              onEntered: root.selectedAppIndex = index
              onClicked: root.launchApp(modelData)
            }
          }
        }

        // Main content (shown when not filtering)
        Column {
          width: parent.width
          height: parent.height - root.headerHeight - root.searchHeight - Style.spacing.lg * 3
          spacing: Style.spacing.lg
          visible: !root.showingFiltered

          // Frequent apps row
          Row {
            width: parent.width
            height: root.frequentIconSize + Style.spacing.md
            spacing: Style.spacing.lg

            Repeater {
              model: root.frequentApps

              Rectangle {
                width: root.frequentIconSize + Style.spacing.md * 2
                height: root.frequentIconSize + Style.spacing.md
                radius: root.cornerRadius
                color: frequentMouse.containsMouse ? root.folderBackground : "transparent"

                Image {
                  anchors.centerIn: parent
                  width: root.frequentIconSize
                  height: root.frequentIconSize
                  source: root.appLibrary && modelData ? root.appLibrary.iconSource(modelData.icon || modelData.id) : ""
                  sourceSize: Qt.size(root.frequentIconSize, root.frequentIconSize)
                  smooth: true
                }

                MouseArea {
                  id: frequentMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  onClicked: root.launchApp(modelData)
                }
              }
            }
          }

          // Folders grid
          GridView {
            id: folderGrid
            width: parent.width
            height: parent.height - root.frequentIconSize - Style.spacing.lg * 2
            clip: true
            cellWidth: root.folderWidth + root.folderSpacing
            cellHeight: root.folderHeight + root.folderSpacing
            model: root.folders.concat([{ isNewFolder: true }])
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
              width: root.folderWidth
              height: root.folderHeight
              radius: root.cornerRadius
              color: root.folderBackground

              Column {
                anchors.fill: parent
                anchors.margins: Style.spacing.md
                spacing: Style.spacing.sm

                // Folder header
                Row {
                  width: parent.width
                  spacing: Style.spacing.sm

                  Text {
                    textFormat: Text.PlainText
                    text: modelData.isNewFolder ? "󰐕" : (modelData.icon || "󰉋")
                    color: root.foreground
                    font.family: Style.font.family
                    font.pixelSize: Style.font.body
                  }

                  Text {
                    textFormat: Text.PlainText
                    text: modelData.isNewFolder ? strings.t("newFolder") : modelData.name
                    color: root.foreground
                    font.family: Style.font.menuFamily
                    font.pixelSize: Style.font.caption
                    font.bold: true
                  }

                  Item { width: 1; height: 1; Layout.fillWidth: true }

                  Text {
                    visible: !modelData.isNewFolder
                    textFormat: Text.PlainText
                    text: (modelData.apps ? modelData.apps.length : 0) + " " + strings.t("apps")
                    color: root.foreground
                    opacity: 0.6
                    font.family: Style.font.menuFamily
                    font.pixelSize: Style.font.caption
                  }
                }

                // App icons grid inside folder
                Grid {
                  width: parent.width
                  columns: 4
                  spacing: Style.spacing.xs
                  visible: !modelData.isNewFolder

                  Repeater {
                    model: modelData.apps ? modelData.apps.slice(0, 8) : []

                    Image {
                      width: root.folderIconSize
                      height: root.folderIconSize
                      source: root.appLibrary && modelData ? root.appLibrary.iconSource(modelData.icon || modelData.id) : ""
                      sourceSize: Qt.size(root.folderIconSize, root.folderIconSize)
                      smooth: true

                      MouseArea {
                        anchors.fill: parent
                        onClicked: root.launchApp(modelData)
                      }
                    }
                  }
                }
              }

              MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                // TODO: Open folder detail view on click
              }
            }
          }
        }

        // Footer hints
        Row {
          width: parent.width
          spacing: Style.spacing.xl

          Row {
            spacing: Style.spacing.xs
            Text {
              textFormat: Text.PlainText
              text: "↵"
              color: root.foreground
              opacity: 0.6
              font.family: Style.font.menuFamily
              font.pixelSize: Style.font.caption
            }
            Text {
              textFormat: Text.PlainText
              text: strings.t("open")
              color: root.foreground
              opacity: 0.6
              font.family: Style.font.menuFamily
              font.pixelSize: Style.font.caption
            }
          }

          Row {
            spacing: Style.spacing.xs
            Text {
              textFormat: Text.PlainText
              text: "esc"
              color: root.foreground
              opacity: 0.6
              font.family: Style.font.menuFamily
              font.pixelSize: Style.font.caption
            }
            Text {
              textFormat: Text.PlainText
              text: strings.t("close")
              color: root.foreground
              opacity: 0.6
              font.family: Style.font.menuFamily
              font.pixelSize: Style.font.caption
            }
          }

          Row {
            spacing: Style.spacing.xs
            Text {
              textFormat: Text.PlainText
              text: strings.t("organize")
              color: root.foreground
              opacity: 0.6
              font.family: Style.font.menuFamily
              font.pixelSize: Style.font.caption
            }
          }
        }
      }
    }
  }
}
