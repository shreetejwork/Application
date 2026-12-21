import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import AppState 1.0

Popup {

    Typography {
        id: editPwdTypography
        scale: 1.0
    }

    id: editPasswordPopup

    property var globalTopBar
    property string errorText: ""
    property bool hasError: false

    enter: Transition {
        ParallelAnimation {

            NumberAnimation {
                property: "opacity"
                from: 0.0
                to: 1.0
                duration: 350
                easing.type: Easing.OutQuad
            }

            NumberAnimation {
                property: "scale"
                from: 0.0
                to: 1.0
                duration: 350
                easing.type: Easing.OutQuad
            }
        }
    }

    exit: Transition {
        ParallelAnimation {

            NumberAnimation {
                property: "opacity"
                from: 1.0
                to: 0.0
                duration: 280
                easing.type: Easing.InQuad
            }

            NumberAnimation {
                property: "scale"
                from: 1.0
                to: 0.0
                duration: 280
                easing.type: Easing.InQuad
            }
        }
    }

    property real baseWidth: 1024
    property real baseHeight: 600

    signal updatePasswordRequested(string userType, string username, string newPassword)
    signal clearRequested()

    function setLoggedInUser()
    {
        if(!GlobalState.hasFullParameterAccess())
        {
            userTypeValue.text = GlobalState.loggedInUserRole
            usernameValue.text = GlobalState.loggedInUserName
        }
    }

    function roleInitial(role)
    {
        switch(role)
        {
        case "Admin":
            return "A"

        case "Supervisor":
            return "S"

        case "Operator":
            return "O"

        default:
            return "U"
        }
    }

    // =====================================================
    // QT 6.5 KEYBOARD FIX
    // =====================================================

    parent: Overlay.overlay

    modal: false
    focus: false

    Overlay.modal: Rectangle {
        color: "#66000000"
    }

    closePolicy: Popup.NoAutoClose

    property real usableHeight: Overlay.overlay
                                ? Overlay.overlay.height * (GlobalState.loginKeyboardRequest ? 0.5 : 1)
                                : height
    width: 520 * scale
    height: GlobalState.loginKeyboardRequest
            ? Math.min(460 * scale, Math.max(0, usableHeight - 16))
            : 460 * scale
    x: (Overlay.overlay.width - width) / 2

    property real baseY:
        (Overlay.overlay.height - height) / 2 - (40 * scale)

    y: GlobalState.loginKeyboardRequest
       ? (usableHeight - height) / 2
       : Math.max(0, baseY)

    onOpened: {

        newPasswordInput.text = ""
        confirmPasswordInput.text = ""
        errorText = ""
        hasError = false

        GlobalState.loginKeyboardRequest = false
        GlobalState.activeInputField = null


        if(GlobalState.hasFullParameterAccess())
        {
            userTypeValue.text = "--- Select ---"
            usernameValue.text = "--- Select ---"
        }
        else
        {
            setLoggedInUser()
        }


        if (selectionPopup.visible)
            selectionPopup.close()
    }

    onClosed: {

        newPasswordInput.focus = false
        confirmPasswordInput.focus = false

        GlobalState.loginKeyboardRequest = false
        GlobalState.activeInputField = null
    }

    background: Rectangle {
        color: "#EBEBEB"

        radius: 20 * scale

        border.color: "#C8C8C8"
        border.width: 1
    }

    // =====================================================
    // CLOSE BUTTON
    // =====================================================

    Rectangle {
        width: 34 * scale
        height: 34 * scale

        radius: width / 2

        color: closeMouse.containsMouse ? "#1A4DB5" : "#1A4DB5"

        anchors.top: parent.top
        anchors.right: parent.right

        anchors.topMargin: 3 * scale
        anchors.rightMargin: 12 * scale

        z: 999

        Text {
            anchors.centerIn: parent

            text: "✕"

            color: "white"


            font.pixelSize: 18
        }

        MouseArea {
            id: closeMouse

            anchors.fill: parent

            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onClicked: {

                GlobalState.loginKeyboardRequest = false
                GlobalState.activeInputField = null

                editPasswordPopup.close()
            }
        }
    }

    // ================= SELECTION POPUP =================

    Popup {
        id: selectionPopup

        modal: false
        focus: false

        anchors.centerIn: Overlay.overlay

        property var modelData: []
        property string title: ""
        property var onSelectCallback

        width: 340 * scale
        height: (4 * 64 * scale) + (64 * scale)

        background: Rectangle {
            radius: 18 * scale

            color: "white"

            border.color: "#E0E3EB"
            border.width: 1
        }

        contentItem: Column {
            anchors.fill: parent

            Rectangle {
                width: parent.width
                height: 64 * scale

                color: "white"

                radius: 18 * scale

                clip: true

                Rectangle {
                    anchors.bottom: parent.bottom

                    width: parent.width
                    height: radius

                    color: "#1A4DB5"
                }

                Text {
                    anchors.centerIn: parent

                    text: selectionPopup.title

                    color: "#1A4DB5"


                    font.pixelSize: 26
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: "#E5E7EB"
            }

            Flickable {
                width: parent.width
                height: 4 * 64 * scale

                contentHeight: listColumn.height

                clip: true

                Column {
                    id: listColumn

                    width: parent.width

                    Repeater {
                        model: selectionPopup.modelData

                        delegate: Rectangle {

                            width: parent.width
                            height: 64 * scale

                            color: mouse.pressed
                                   ? "#E8EDFF"
                                   : (index % 2 === 0
                                      ? "#FFFFFF"
                                      : "#FAFBFF")

                            Rectangle {
                                anchors.bottom: parent.bottom

                                width: parent.width
                                height: 1

                                color: "#F0F0F0"
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter

                                anchors.left: parent.left
                                anchors.leftMargin: 20 * scale

                                text: modelData

                                font.pixelSize: 22


                                color: "#1A1A2E"
                            }

                            MouseArea {
                                anchors.fill: parent

                                onClicked: {

                                    selectionPopup.close()

                                    if (selectionPopup.onSelectCallback)
                                        selectionPopup.onSelectCallback(modelData)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ================= MAIN UI =================

    contentItem: Flickable {
        id: flick

        anchors.fill: parent
        anchors.margins: 28 * scale

        contentHeight: columnContent.height

        clip: true

        function adjustView(item) {

            Qt.callLater(function() {

                var itemY = item.mapToItem(columnContent, 0, 0).y

                contentY = Math.max(0, itemY - (height * 0.28))
            })
        }

        ColumnLayout {
            id: columnContent

            width: flick.width

            spacing: 14 * scale

            Text {
                text: "Change Password"

                font.pixelSize: editPwdTypography.title


                color: "#1A4DB5"
            }

            // USER TYPE

            Rectangle {
                Layout.fillWidth: true

                height: 58 * scale

                radius: 10 * scale

                color: "#F2F2F2"

                border.color: "#1A4DB5"

                Text {
                    id: userTypeValue

                    anchors.left: parent.left
                    anchors.leftMargin: 18 * scale
                    anchors.verticalCenter: parent.verticalCenter

                    text: "--- Select ---"

                    font.pixelSize: editPwdTypography.body

                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 18 * scale
                    anchors.verticalCenter: parent.verticalCenter

                    text: "Usertype"

                    color: "#AAAAAA"

                    font.pixelSize: editPwdTypography.body

                }

                MouseArea {
                    anchors.fill: parent

                    enabled: GlobalState.hasFullParameterAccess()

                    onClicked: {

                        selectionPopup.title = "Select User Type"

                        selectionPopup.modelData = [
                            "Admin",
                            "Supervisor",
                            "Operator"
                        ]

                        selectionPopup.onSelectCallback = function(val) {
                            userTypeValue.text = val
                        }

                        selectionPopup.open()
                    }
                }
            }

            // USERNAME

            Rectangle {
                Layout.fillWidth: true

                height: 58 * scale

                radius: 10 * scale

                color: "#F2F2F2"

                border.color: "#1A4DB5"

                Text {
                    id: usernameValue

                    anchors.left: parent.left
                    anchors.leftMargin: 18 * scale
                    anchors.verticalCenter: parent.verticalCenter

                    text: "--- Select ---"

                    font.pixelSize: editPwdTypography.body

                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 18 * scale
                    anchors.verticalCenter: parent.verticalCenter

                    text: "Username"

                    color: "#AAAAAA"

                    font.pixelSize: editPwdTypography.body

                }

                MouseArea {
                    anchors.fill: parent

                    enabled: GlobalState.hasFullParameterAccess()

                    onClicked: {

                        if (userTypeValue.text === "--- Select ---")
                            return

                        selectionPopup.title = "Select Username"

                        var users =
                                databaseManager.getUsersByRole(
                                    userTypeValue.text)

                        if (userTypeValue.text === "Admin" &&
                                !databaseManager.isDefaultUserEnabled()) {
                            var selectableUsers = []
                            for (var i = 0; i < users.length; i++) {
                                if (users[i] !== "DefaultUser")
                                    selectableUsers.push(users[i])
                            }
                            users = selectableUsers
                        }

                        selectionPopup.modelData = users

                        selectionPopup.onSelectCallback = function(val) {

                            usernameValue.text = val
                        }

                        selectionPopup.open()
                    }
                }
            }

            // NEW PASSWORD

            Rectangle {
                Layout.fillWidth: true

                height: 58 * scale

                radius: 10 * scale

                color: "#F2F2F2"

                border.color: "#1A4DB5"

                TextField {
                    id: newPasswordInput

                    anchors.left: parent.left
                    anchors.right: toggle.left

                    anchors.leftMargin: 18 * scale
                    anchors.rightMargin: 8 * scale
                    anchors.verticalCenter: parent.verticalCenter

                    property bool isPasswordField: true

                    echoMode: TextInput.Password

                    font.pixelSize: editPwdTypography.heading


                    color: "#000000"

                    inputMethodHints: Qt.ImhNone

                    background: null

                    padding: 0

                    activeFocusOnPress: true
                    activeFocusOnTab: true

                    onAccepted: {
                        confirmPasswordInput.forceActiveFocus()
                    }

                    onTextChanged: {
                        editPasswordPopup.errorText = ""
                        editPasswordPopup.hasError = false
                    }

                    onActiveFocusChanged: {

                        if (activeFocus) {

                            GlobalState.activeInputField = newPasswordInput
                            GlobalState.loginKeyboardRequest = true

                            if (flick)
                                flick.adjustView(newPasswordInput)
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent

                    acceptedButtons: Qt.LeftButton

                    onPressed: {

                        newPasswordInput.forceActiveFocus()

                        GlobalState.activeInputField = newPasswordInput
                        GlobalState.loginKeyboardRequest = true

                        if (flick)
                            flick.adjustView(newPasswordInput)

                        mouse.accepted = false
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 18 * scale
                    anchors.verticalCenter: parent.verticalCenter

                    text: "New Password"

                    color: "#AAAAAA"

                    font.pixelSize: editPwdTypography.body


                    visible: newPasswordInput.text.length === 0
                }

                Rectangle {
                    id: toggle

                    anchors.right: parent.right
                    anchors.rightMargin: 12 * scale
                    anchors.verticalCenter: parent.verticalCenter

                    width: 50 * scale
                    height: 32 * scale

                    color: "transparent"

                    visible: newPasswordInput.text.length > 0

                    Text {
                        anchors.centerIn: parent

                        text: newPasswordInput.echoMode === TextInput.Password
                              ? "Show"
                              : "Hide"

                        font.pixelSize: 16

                        color: "#1A4DB5"


                    }

                    MouseArea {
                        anchors.fill: parent

                        onClicked: {

                            newPasswordInput.echoMode =
                                    newPasswordInput.echoMode === TextInput.Password
                                    ? TextInput.Normal
                                    : TextInput.Password
                        }
                    }
                }
            }

            // CONFIRM PASSWORD

            Rectangle {
                Layout.fillWidth: true

                height: 58 * scale

                radius: 10 * scale

                color: "#F2F2F2"

                border.color: "#1A4DB5"

                TextField {
                    id: confirmPasswordInput

                    anchors.left: parent.left
                    anchors.right: toggle2.left

                    anchors.leftMargin: 18 * scale
                    anchors.rightMargin: 8 * scale
                    anchors.verticalCenter: parent.verticalCenter

                    property bool isPasswordField: true

                    echoMode: TextInput.Password

                    font.pixelSize: editPwdTypography.heading


                    color: "#000000"

                    inputMethodHints: Qt.ImhNone

                    background: null

                    padding: 0

                    activeFocusOnPress: true
                    activeFocusOnTab: true

                    onAccepted: {

                        GlobalState.loginKeyboardRequest = false
                        editPasswordPopup.close()
                    }

                    onTextChanged: {
                        editPasswordPopup.errorText = ""
                        editPasswordPopup.hasError = false
                    }

                    onActiveFocusChanged: {

                        if (activeFocus) {

                            GlobalState.activeInputField = confirmPasswordInput
                            GlobalState.loginKeyboardRequest = true

                            if (flick)
                                flick.adjustView(confirmPasswordInput)
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent

                    acceptedButtons: Qt.LeftButton

                    onPressed: {

                        confirmPasswordInput.forceActiveFocus()

                        GlobalState.activeInputField = confirmPasswordInput
                        GlobalState.loginKeyboardRequest = true

                        if (flick)
                            flick.adjustView(confirmPasswordInput)

                        mouse.accepted = false
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 18 * scale
                    anchors.verticalCenter: parent.verticalCenter

                    text: "Confirm"

                    color: "#AAAAAA"

                    font.pixelSize: editPwdTypography.body


                    visible: confirmPasswordInput.text.length === 0
                }

                Rectangle {
                    id: toggle2

                    anchors.right: parent.right
                    anchors.rightMargin: 12 * scale
                    anchors.verticalCenter: parent.verticalCenter

                    width: 50 * scale
                    height: 32 * scale

                    color: "transparent"

                    visible: confirmPasswordInput.text.length > 0

                    Text {
                        anchors.centerIn: parent

                        text: confirmPasswordInput.echoMode === TextInput.Password
                              ? "Show"
                              : "Hide"

                        font.pixelSize: 16

                        color: "#1A4DB5"


                    }

                    MouseArea {
                        anchors.fill: parent

                        onClicked: {

                            confirmPasswordInput.echoMode =
                                    confirmPasswordInput.echoMode === TextInput.Password
                                    ? TextInput.Normal
                                    : TextInput.Password
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true

                text: editPasswordPopup.errorText
                color: "#FF3B30"
                font.pixelSize: editPwdTypography.bodySmall
                visible: editPasswordPopup.hasError
                wrapMode: Text.WordWrap
            }

            // BUTTONS

            Row {
                Layout.alignment: Qt.AlignHCenter

                spacing: 20 * scale

                Rectangle {
                    width: 160 * scale
                    height: 52 * scale

                    radius: 10 * scale

                    color: "#1A4DB5"

                    Text {
                        anchors.centerIn: parent

                        text: "Update"

                        color: "white"

                        font.pixelSize: editPwdTypography.body
                    }

                    MouseArea {
                        anchors.fill: parent

                        onClicked: {

                            if (userTypeValue.text === "--- Select ---" ||
                                    usernameValue.text === "--- Select ---" ||
                                    newPasswordInput.text.trim() === "" ||
                                    confirmPasswordInput.text.trim() === "")
                            {
                                return
                            }

                            if (!databaseManager.isPasswordValid(newPasswordInput.text))
                            {
                                editPasswordPopup.errorText =
                                        "Password must be at least 6 characters and include an uppercase letter, a number, and a special character."
                                editPasswordPopup.hasError = true
                                return
                            }

                            if (newPasswordInput.text !== confirmPasswordInput.text)
                            {
                                if (editPasswordPopup.globalTopBar &&
                                        editPasswordPopup.globalTopBar.showNotification)
                                {
                                    editPasswordPopup.globalTopBar.showNotification(
                                        "✗ Passwords do not match"
                                    )
                                }

                                return
                            }

                            var success =
                                    databaseManager.updatePassword(
                                        userTypeValue.text,
                                        usernameValue.text,
                                        newPasswordInput.text)

                            if (success)
                            {

                                // =================================================
                                // PASSWORD CHANGE AUDIT TRAIL
                                // =================================================


                                // User who performed password change
                                var loggedRole = GlobalState.loggedInUserRole

                                var loggedInitial =
                                        editPasswordPopup.roleInitial(loggedRole)

                                var changedBy =
                                        loggedInitial + "/" + GlobalState.loggedInUserName



                                // User whose password was changed
                                var targetRole =
                                        userTypeValue.text

                                var targetInitial =
                                        editPasswordPopup.roleInitial(targetRole)

                                var passwordChangedFor =
                                        targetInitial + "/" + usernameValue.text



                                var auditSaved =
                                        databaseManager.addAuditTrailRecord(
                                            changedBy,
                                            "",
                                            passwordChangedFor,
                                            "User PW Changed"
                                        )


                                if (editPasswordPopup.globalTopBar &&
                                        editPasswordPopup.globalTopBar.showNotification)
                                {
                                    editPasswordPopup.globalTopBar.showNotification(
                                        "✓ Password updated successfully"
                                    )
                                }


                                userTypeValue.text = "--- Select ---"
                                usernameValue.text = "--- Select ---"

                                newPasswordInput.text = ""
                                confirmPasswordInput.text = ""

                                GlobalState.loginKeyboardRequest = false
                                GlobalState.activeInputField = null

                                editPasswordPopup.close()
                            }
                            else
                            {
                                if (editPasswordPopup.globalTopBar &&
                                        editPasswordPopup.globalTopBar.showNotification)
                                {
                                    editPasswordPopup.globalTopBar.showNotification(
                                        "✗ Failed to update password"
                                    )
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    width: 160 * scale
                    height: 52 * scale

                    radius: 10 * scale

                    border.color: "#1A4DB5"
                    border.width: 2

                    color: "white"

                    Text {
                        anchors.centerIn: parent

                        text: "Clear"

                        color: "#1A4DB5"

                        font.pixelSize: editPwdTypography.body
                    }

                    MouseArea {
                        anchors.fill: parent

                        onClicked: {

                            userTypeValue.text = "--- Select ---"
                            usernameValue.text = "--- Select ---"

                            newPasswordInput.text = ""
                            confirmPasswordInput.text = ""
                            editPasswordPopup.errorText = ""
                            editPasswordPopup.hasError = false

                            editPasswordPopup.clearRequested()
                        }
                    }
                }
            }
        }
    }
}
