import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AppState 1.0
import Backend 1.0

import "../components"

Item {
    id: root
    anchors.fill: parent

    property var globalTopBar
    property bool defaultUserEnabled: databaseManager.isDefaultUserEnabled()

    property real baseWidth: 1024
    property real baseHeight: 600
    property real scale: Math.min(width / baseWidth, height / baseHeight)

    ParameterAuthorityPopup {
        id: parameterAuthorityPopup
    }

    function updateDefaultUserEnabled(enabled) {
        if (!databaseManager.setDefaultUserEnabled(enabled)) {
            console.error("Failed to update Default User setting.")
            if (globalTopBar && globalTopBar.showNotification)
                globalTopBar.showNotification("✗ Failed to update Default User setting")
            return false
        }

        defaultUserEnabled = enabled
        if (globalTopBar && globalTopBar.showNotification)
            globalTopBar.showNotification(
                        enabled
                        ? "✓ Default User enabled"
                        : "✓ Default User disabled")
        return true
    }

    MachineModelPopup {
        id: machineModelPopup
        uiScale: root.scale
    }

    Rectangle {
    Typography {
        id: screenTypography
        scale: root.scale || 1.0
    }
        anchors.fill: parent
        color: "#F5F7FC"

        Flickable {
            id: developerScroll
            anchors.fill: parent
            anchors.margins: 30 * root.scale
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: developerContent.implicitHeight

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }

            Column {
                id: developerContent
                width: parent.width
                spacing: 24 * root.scale

            // ===== HEADER =====
            Column {
                spacing: 6

                Text {
                    text: "Developer Settings"
                    font.pixelSize: 28

                    color: "#1A4DB5"
                }

                Rectangle {
                    width: 70 * root.scale
                    height: 4 * root.scale
                    radius: 2 * root.scale
                    color: "#1A4DB5"
                }
            }

            // ===== CARDS =====
            Flow {
                id: flow
                width: parent.width
                spacing: 20 * root.scale


                property real cardWidth: (width - (spacing * 2)) / 3

                // ===== Default User =====
                Rectangle {
                    width: flow.cardWidth
                    height: 120 * root.scale
                    radius: 16
                    color: "#FFFFFF"
                    border.color: "#E5E7EB"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16

                        ColumnLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "Default User"
                                font.pixelSize: 20
                                color: "#111827"
                            }

                            Text {
                                text: root.defaultUserEnabled
                                      ? "Default User On"
                                      : "Default User Off"
                                font.pixelSize: 16
                                color: "#6B7280"
                            }
                        }

                        DDButton {
                            id: defaultUserToggle

                            width: 90 * root.scale
                            height: 36 * root.scale
                            toggled: root.defaultUserEnabled

                            onToggleRequested: {
                                var requestedState = toggled
                                if (!root.updateDefaultUserEnabled(requestedState))
                                    toggled = root.defaultUserEnabled
                            }
                        }
                    }
                }

                // ===== Card 1 =====
                Rectangle {
                    width: flow.cardWidth
                    height: 120 * root.scale
                    radius: 16
                    color: "#FFFFFF"
                    border.color: "#E5E7EB"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16

                        ColumnLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "D-Duster"
                                font.pixelSize: 20

                                color: "#111827"
                            }

                            Text {
                                text: GlobalState.showDDuster
                                      ? "D-duster Screen On"
                                      : "D-duster Screen Off"
                                font.pixelSize: 16
                                color: "#6B7280"
                            }
                        }

                        DDButton {
                            width: 90 * root.scale
                            height: 36 * root.scale

                            toggled: GlobalState.showDDuster

                            onToggledChanged: {
                                GlobalState.showDDuster = toggled

                                var machineType = toggled
                                    ? "Combo (MD+DD)"
                                    : "Only MD"

                                databaseManager.saveMachineInfo(
                                    GlobalState.supplierName,
                                    GlobalState.serialNumber,
                                    GlobalState.machineId,
                                    GlobalState.userName,
                                    GlobalState.location,
                                    machineType
                                )
                            }
                        }
                    }
                }
                // ===== Card 2 =====
                Rectangle {
                    width: flow.cardWidth
                    height: 120 * root.scale
                    radius: 16
                    color: "#FFFFFF"
                    border.color: "#E5E7EB"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16

                        ColumnLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "N/W Settings"
                                font.pixelSize: 20

                                color: "#111827"
                            }

                            Text {
                                text: GlobalState.showNetworkScreen
                                      ? "N/W Screen On"
                                      : "N/W Screen Off"
                                font.pixelSize: 16
                                color: "#6B7280"
                            }
                        }

                        DDButton {
                            width: 90 * root.scale
                            height: 36 * root.scale

                            toggled: GlobalState.showNetworkScreen

                            onToggledChanged: {
                                GlobalState.showNetworkScreen = toggled
                            }
                        }
                    }
                }
                // ===== Printer Settings =====
                Rectangle {
                    width: flow.cardWidth
                    height: 120 * root.scale
                    radius: 16
                    color: "#FFFFFF"
                    border.color: "#E5E7EB"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16

                        ColumnLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "Printer Settings"
                                font.pixelSize: 20
                                color: "#111827"
                            }

                            Text {
                                text: GlobalState.showPrinterSettings
                                      ? "Printer Settings On"
                                      : "Printer Settings Off"
                                font.pixelSize: 16
                                color: "#6B7280"
                            }
                        }

                        DDButton {
                            width: 90 * root.scale
                            height: 36 * root.scale
                            toggled: GlobalState.showPrinterSettings

                            onToggledChanged: {
                                GlobalState.showPrinterSettings = toggled
                            }
                        }
                    }
                }
                // ===== Card 3 =====
                Rectangle {
                    width: flow.cardWidth
                    height: 120 * root.scale
                    radius: 16
                    color: "#FFFFFF"
                    border.color: "#E5E7EB"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16

                        ColumnLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "Audit Trail Report"
                                font.pixelSize: 20

                                color: "#111827"
                            }

                            Text {
                                text: GlobalState.showAuditTrail
                                      ? "Audit Trail On"
                                      : "Audit Trail Off"
                                font.pixelSize: 16
                                color: "#6B7280"
                            }
                        }

                        DDButton {
                            width: 90 * root.scale
                            height: 36 * root.scale

                            toggled: GlobalState.showAuditTrail

                            onToggledChanged: {
                                GlobalState.showAuditTrail = toggled
                            }
                        }
                    }
                }

                // ===== Card 4 =====
                Rectangle {
                    width: flow.cardWidth
                    height: 120 * root.scale
                    radius: 16
                    color: "#FFFFFF"
                    border.color: "#E5E7EB"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16

                        ColumnLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "Product Library"
                                font.pixelSize: 20

                                color: "#111827"
                            }

                            Text {
                                text: GlobalState.showProductLib
                                      ? "Product Library On"
                                      : "Product Library Off"
                                font.pixelSize: 16
                                color: "#6B7280"
                            }
                        }

                        DDButton {
                            width: 90 * root.scale
                            height: 36 * root.scale

                            toggled: GlobalState.showProductLib

                            onToggledChanged: {
                                GlobalState.showProductLib = toggled
                            }
                        }
                    }
                }

                // ===== Card 5 =====
                Rectangle {
                    width: flow.cardWidth
                    height: 120 * root.scale
                    radius: 16
                    color: "#FFFFFF"
                    border.color: "#E5E7EB"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16

                        ColumnLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "Tracking"
                                font.pixelSize: 20

                                color: "#111827"
                            }

                            Text {
                                text: GlobalState.showTrackingScreen
                                      ? "Tracking On"
                                      : "Tracking Off"
                                font.pixelSize: 16
                                color: "#6B7280"
                            }
                        }

                        DDButton {
                            width: 90 * root.scale
                            height: 36 * root.scale

                            toggled: GlobalState.showTrackingScreen

                            onToggledChanged: {
                                GlobalState.showTrackingScreen = toggled
                            }
                        }
                    }
                }

                // ===== Card 6 : Baud Rate =====
                Rectangle {
                    width: flow.cardWidth
                    height: 120 * root.scale
                    radius: 16
                    color: "#FFFFFF"
                    border.color: "#E5E7EB"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16

                        ColumnLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "X-Y Plot Screen"
                                font.pixelSize: 20
                                color: "#111827"
                            }

                            Text {
                                text: GlobalState.showXyPlotScreen
                                      ? "X-Y Plot Screen On"
                                      : "X-Y Plot Screen Off"
                                font.pixelSize: 16
                                color: "#6B7280"
                            }
                        }

                        DDButton {
                            width: 90 * root.scale
                            height: 36 * root.scale

                            toggled: GlobalState.showXyPlotScreen

                            onToggledChanged: {
                                GlobalState.showXyPlotScreen = toggled
                            }
                        }
                    }
                }

                // ===== Baud Rate =====
                Rectangle {
                    width: flow.cardWidth
                    height: 120 * root.scale
                    radius: 16
                    color: "#FFFFFF"
                    border.color: "#E5E7EB"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16

                        ColumnLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "Waveform Screen"
                                font.pixelSize: 20
                                color: "#111827"
                            }

                            Text {
                                text: GlobalState.showWaveformScreen
                                      ? "Waveform Screen On"
                                      : "Waveform Screen Off"
                                font.pixelSize: 16
                                color: "#6B7280"
                            }
                        }

                        DDButton {
                            width: 90 * root.scale
                            height: 36 * root.scale

                            toggled: GlobalState.showWaveformScreen

                            onToggledChanged: {
                                GlobalState.showWaveformScreen = toggled
                            }
                        }

                    }
                }

                // ===== Card 6 : Baud Rate =====
                Rectangle {
                    width: flow.cardWidth
                    height: 120 * root.scale
                    radius: 16
                    color: "#FFFFFF"
                    border.color: "#E5E7EB"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Text {
                                text: "Baud Rate"
                                font.pixelSize: 20
                                color: "#111827"
                            }

                            Text {
                                text: GlobalState.baudRate + " bps"
                                font.pixelSize: 16
                                color: "#6B7280"
                            }
                        }

                        ComboBox {
                            id: baudRateCombo

                            Layout.preferredWidth: 180 * root.scale
                            Layout.preferredHeight: 52 * root.scale

                            model: [
                                "115200",
                                "256000"
                            ]

                            currentIndex: GlobalState.baudRate === 256000 ? 1 : 0

                            font.pixelSize: 18 * root.scale

                            // Main button
                            background: Rectangle {
                                radius: 8 * root.scale
                                color: baudRateCombo.pressed ? "#E5E7EB" : "#FFFFFF"
                                border.width: 1.5 * root.scale
                                border.color: "#D0D8EC"
                            }

                            contentItem: Text {
                                leftPadding: 16 * root.scale
                                rightPadding: 42 * root.scale

                                text: baudRateCombo.displayText
                                font.pixelSize: 18 * root.scale
                                color: "#1A1A1A"
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                            }

                            // Large, easy-to-touch arrow area
                            indicator: Canvas {
                                x: baudRateCombo.width - width - 12 * root.scale
                                y: (baudRateCombo.height - height) / 2

                                width: 24 * root.scale
                                height: 24 * root.scale

                                onPaint: {
                                    var ctx = getContext("2d")
                                    ctx.clearRect(0, 0, width, height)

                                    ctx.beginPath()
                                    ctx.moveTo(5 * root.scale, 8 * root.scale)
                                    ctx.lineTo(12 * root.scale, 16 * root.scale)
                                    ctx.lineTo(19 * root.scale, 8 * root.scale)

                                    ctx.lineWidth = 2.5 * root.scale
                                    ctx.strokeStyle = "#1A4DB5"
                                    ctx.lineCap = "round"
                                    ctx.lineJoin = "round"
                                    ctx.stroke()
                                }
                            }

                            // Touch-friendly popup
                            popup: Popup {
                                y: baudRateCombo.height + 6 * root.scale

                                width: baudRateCombo.width
                                padding: 6 * root.scale

                                background: Rectangle {
                                    radius: 8 * root.scale
                                    color: "#FFFFFF"
                                    border.width: 1.5 * root.scale
                                    border.color: "#D0D8EC"
                                }

                                contentItem: ListView {
                                    implicitHeight: contentHeight
                                    clip: true

                                    model: baudRateCombo.popup.visible
                                           ? baudRateCombo.delegateModel
                                           : null

                                    delegate: ItemDelegate {
                                        width: baudRateCombo.width - 12 * root.scale
                                        height: 52 * root.scale

                                        highlighted: ListView.isCurrentItem

                                        contentItem: Text {
                                            text: modelData
                                            font.pixelSize: 18 * root.scale
                                            color: "#1A1A1A"
                                            verticalAlignment: Text.AlignVCenter
                                            leftPadding: 14 * root.scale
                                        }

                                        background: Rectangle {
                                            radius: 6 * root.scale
                                            color: highlighted ? "#E5E7EB" : "#FFFFFF"
                                        }

                                        onClicked: {
                                            baudRateCombo.currentIndex = index
                                            baudRateCombo.popup.close()

                                            var selectedBaudRate = parseInt(modelData)

                                            if (selectedBaudRate === 115200 ||
                                                selectedBaudRate === 256000) {

                                                GlobalState.baudRate = selectedBaudRate
                                                SerialManager.setBaudRate(selectedBaudRate)
                                            }
                                        }
                                    }

                                }
                            }

                            // Keep keyboard/mouse activation working too
                            onActivated: {
                                var selectedBaudRate = parseInt(currentText)

                                if (selectedBaudRate === 115200 ||
                                    selectedBaudRate === 256000) {

                                    GlobalState.baudRate = selectedBaudRate
                                    SerialManager.setBaudRate(selectedBaudRate)
                                }
                            }
                        }
                    }
                }

                // ===== Defect Card =====
                Rectangle {
                    width: flow.cardWidth
                    height: 120 * root.scale
                    radius: 16
                    color: "#FFFFFF"
                    border.color: "#E5E7EB"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 16

                        ColumnLayout {
                            Layout.fillWidth: true

                            Text {
                                text: "Defect Card"
                                font.pixelSize: 20
                                color: "#111827"
                            }

                            Text {
                                text: GlobalState.showDefectCard
                                      ? "Defect Card On"
                                      : "Defect Card Off"
                                font.pixelSize: 16
                                color: "#6B7280"
                            }
                        }

                        DDButton {
                            width: 90 * root.scale
                            height: 36 * root.scale
                            toggled: GlobalState.showDefectCard

                            onToggledChanged: {
                                GlobalState.showDefectCard = toggled
                            }
                        }
                    }
                }

                }

                Item {
                    width: flow.width
                    height: 120 * root.scale

                    Row {
                        anchors.fill: parent
                        spacing: flow.spacing

                        Rectangle {
                            width: flow.cardWidth
                            height: parent.height
                            radius: 16
                            color: "#FFFFFF"
                            border.color: "#E5E7EB"

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 16
                                spacing: 8 * root.scale

                                Text {
                                    text: "Give User Authority"
                                    font.pixelSize: 20
                                    color: "#111827"
                                }

                                Rectangle {
                                    Layout.preferredWidth: 132 * root.scale
                                    Layout.preferredHeight: 34 * root.scale
                                    radius: 6 * root.scale
                                    color: openAuthorityArea.pressed
                                           ? "#163E91" : "#1A4DB5"

                                    Text {
                                        anchors.centerIn: parent
                                        text: "Configure"
                                        color: "#FFFFFF"
                                        font.pixelSize: Math.max(12, 14 * root.scale)
                                        font.weight: Font.Medium
                                    }

                                    MouseArea {
                                        id: openAuthorityArea
                                        anchors.fill: parent
                                        onClicked: parameterAuthorityPopup.open()
                                    }
                                }
                            }
                        }

                        Rectangle {
                            width: flow.cardWidth
                            height: parent.height
                            radius: 16
                            color: "#FFFFFF"
                            border.color: "#E5E7EB"

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 16

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "Machine Model"
                                        font.pixelSize: 20
                                        color: "#111827"
                                    }

                                    Text {
                                        text: GlobalState.machineModel || "Not configured"
                                        font.pixelSize: 16
                                        color: "#6B7280"
                                    }
                                }

                                Rectangle {
                                    Layout.preferredWidth: 132 * root.scale
                                    Layout.preferredHeight: 34 * root.scale
                                    radius: 6 * root.scale
                                    color: openMachineModelArea.pressed
                                           ? "#163E91" : "#1A4DB5"

                                    Text {
                                        anchors.centerIn: parent
                                        text: "Configure"
                                        color: "#FFFFFF"
                                        font.pixelSize: Math.max(12, 14 * root.scale)
                                        font.weight: Font.Medium
                                    }

                                    MouseArea {
                                        id: openMachineModelArea
                                        anchors.fill: parent
                                        onClicked: machineModelPopup.open()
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
