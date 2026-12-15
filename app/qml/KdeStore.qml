import QtQuick
import org.kde.newstuff as NewStuff

// KDE Store browser (KNewStuff). `configFile` picks what to browse:
// plasmoids.knsrc (widgets), icons.knsrc, konsole.knsrc (terminal colour schemes)…
NewStuff.Page {
    property string label: "KDE Store"
    title: label
}
