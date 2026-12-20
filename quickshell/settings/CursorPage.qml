pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.panels

ColumnLayout {
    id: page

    required property ThemeState theme

    spacing: Theme.sm

    ThemeHeading { title: "Cursor"; theme: page.theme }
    CursorPicker {
        Layout.fillWidth: true
        listRows: 10
        current: page.theme.current
        themeDir: page.theme.themeDir
        onApplyRequested: args => page.theme.apply(args)
    }
}
