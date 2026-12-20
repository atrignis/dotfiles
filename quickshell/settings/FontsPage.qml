pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.panels

ColumnLayout {
    id: page

    required property ThemeState theme

    spacing: Theme.sm

    ThemeHeading { title: "Fonts"; theme: page.theme }
    FontPicker {
        Layout.fillWidth: true
        listRows: 9
        current: page.theme.current
        themeDir: page.theme.themeDir
        onApplyRequested: args => page.theme.apply(args)
    }
}
