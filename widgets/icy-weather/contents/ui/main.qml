import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

// Current weather from Open-Meteo (https://open-meteo.com), no API key needed.
PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    IcyStyle { id: pal; syncTheme: true }

    readonly property string city: String(pal.cfg.city || "").trim()
    readonly property bool fahrenheit: pal.cfg.fahrenheit

    property string place: ""
    property real lat: NaN
    property real lon: NaN
    property var current: null
    property var daily: null
    property string status: city ? "Loading…" : "Set your city in Configure…"

    function get(url, ok) {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            if (xhr.status === 200) {
                try { ok(JSON.parse(xhr.responseText)); }
                catch (e) { root.status = "Bad response"; }
            } else {
                root.status = current ? root.status : "Offline: retrying";
            }
        };
        xhr.open("GET", url);
        xhr.send();
    }

    function geocode() {
        current = null;
        lat = NaN;
        if (!city) {
            status = "Set your city in Configure…";
            return;
        }
        status = "Loading…";
        get("https://geocoding-api.open-meteo.com/v1/search?count=1&format=json&name=" + encodeURIComponent(city), data => {
            if (!data.results || !data.results.length) {
                root.status = "City not found: " + root.city;
                return;
            }
            const r = data.results[0];
            root.lat = r.latitude;
            root.lon = r.longitude;
            root.place = r.name + (r.country_code ? ", " + r.country_code : "");
            root.refresh();
        });
    }

    function refresh() {
        if (isNaN(lat))
            return geocode();
        let url = "https://api.open-meteo.com/v1/forecast?latitude=" + lat + "&longitude=" + lon
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day"
            + "&daily=temperature_2m_max,temperature_2m_min,sunrise,sunset&forecast_days=1&timezone=auto";
        if (fahrenheit)
            url += "&temperature_unit=fahrenheit&wind_speed_unit=mph";
        get(url, data => {
            root.current = data.current;
            root.daily = data.daily;
            root.status = "";
        });
    }

    onCityChanged: geocode()
    onFahrenheitChanged: refresh()
    Component.onCompleted: geocode()

    Timer {
        interval: Math.max(5, pal.cfg.refreshMinutes) * 60000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    // WMO weather codes -> text and Breeze icon
    function describe(code) {
        if (code === 0) return "Clear sky";
        if (code === 1) return "Mainly clear";
        if (code === 2) return "Partly cloudy";
        if (code === 3) return "Overcast";
        if (code === 45 || code === 48) return "Fog";
        if (code >= 51 && code <= 55) return "Drizzle";
        if (code === 56 || code === 57) return "Freezing drizzle";
        if (code >= 61 && code <= 65) return code === 65 ? "Heavy rain" : "Rain";
        if (code === 66 || code === 67) return "Freezing rain";
        if (code >= 71 && code <= 77) return code === 75 ? "Heavy snow" : "Snow";
        if (code >= 80 && code <= 82) return "Showers";
        if (code === 85 || code === 86) return "Snow showers";
        if (code >= 95) return "Thunderstorm";
        return "—";
    }
    function icon(code, day) {
        const n = day ? "" : "-night";
        if (code === 0 || code === 1) return "weather-clear" + n;
        if (code === 2) return "weather-few-clouds" + n;
        if (code === 3) return "weather-overcast";
        if (code === 45 || code === 48) return "weather-fog";
        if (code >= 51 && code <= 55) return "weather-showers-scattered";
        if (code === 56 || code === 57 || code === 66 || code === 67) return "weather-freezing-rain";
        if (code >= 61 && code <= 65) return "weather-showers";
        if (code >= 71 && code <= 77) return "weather-snow";
        if (code >= 80 && code <= 82) return "weather-showers" + (day ? "-day" : "-night");
        if (code === 85 || code === 86) return "weather-snow-scattered";
        if (code >= 95) return "weather-storm";
        return "weather-none-available";
    }
    function timeOf(iso) {
        if (!iso) return "—";
        const t = iso.split("T")[1] || "";
        const parts = t.split(":");
        let hh = parseInt(parts[0]);
        const mm = parts[1] || "00";
        if (pal.cfg.use24h)
            return String(hh).padStart(2, "0") + ":" + mm;
        const ap = hh >= 12 ? "PM" : "AM";
        hh = hh % 12 || 12;
        return hh + ":" + mm + " " + ap;
    }

    readonly property string unit: fahrenheit ? "°F" : "°C"
    readonly property string windUnit: fahrenheit ? "mph" : "km/h"

    component Stat: RowLayout {
        property string iconName
        property string value
        property color tint
        property real unit
        property string fontFamily
        spacing: unit * 0.25
        Kirigami.Icon {
            Layout.preferredWidth: parent.unit * 0.8
            Layout.preferredHeight: parent.unit * 0.8
            source: parent.iconName
            isMask: true
            color: parent.tint
        }
        Text {
            text: parent.value
            color: parent.tint
            font.family: parent.fontFamily
            font.pixelSize: parent.unit * 0.72
        }
    }

    fullRepresentation: IcyCard {
        id: card
        preferredW: 16
        preferredH: 8

        Text {
            anchors.centerIn: parent
            width: parent.width
            visible: !root.current
            text: root.status
            color: pal.subtext
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.family: pal.font
            font.pixelSize: card.u * 0.8
        }

        ColumnLayout {
            anchors.fill: parent
            visible: !!root.current
            spacing: card.u * 0.3

            RowLayout {
                Layout.fillWidth: true
                spacing: card.u * 0.6

                Text {
                    text: root.current ? Math.round(root.current.temperature_2m) + root.unit : ""
                    color: pal.text
                    font.family: pal.font
                    font.pixelSize: card.u * 2.4
                    font.weight: Font.Light
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Text {
                        Layout.fillWidth: true
                        text: root.current ? root.describe(root.current.weather_code) : ""
                        color: pal.text
                        elide: Text.ElideRight
                        font.family: pal.font
                        font.pixelSize: card.u * 0.9
                        font.weight: Font.DemiBold
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.place
                        color: pal.subtext
                        elide: Text.ElideRight
                        font.family: pal.font
                        font.pixelSize: card.u * 0.75
                    }
                }
                Kirigami.Icon {
                    Layout.preferredWidth: card.u * 3
                    Layout.preferredHeight: card.u * 3
                    source: root.current ? root.icon(root.current.weather_code, root.current.is_day === 1) : ""
                }
            }

            Item { Layout.fillHeight: true }

            Flow {
                Layout.fillWidth: true
                spacing: card.u * 0.7

                Stat {
                    unit: card.u; tint: pal.subtext; fontFamily: pal.font
                    iconName: "temperature-normal"
                    value: root.current ? "Feels " + Math.round(root.current.apparent_temperature) + "°" : ""
                }
                Stat {
                    unit: card.u; tint: pal.subtext; fontFamily: pal.font
                    iconName: "raindrop"
                    value: root.current ? root.current.relative_humidity_2m + "%" : ""
                }
                Stat {
                    unit: card.u; tint: pal.subtext; fontFamily: pal.font
                    iconName: "weather-windy"
                    value: root.current ? Math.round(root.current.wind_speed_10m) + " " + root.windUnit : ""
                }
                Stat {
                    unit: card.u; tint: pal.subtext; fontFamily: pal.font
                    iconName: "go-up"
                    value: root.daily ? Math.round(root.daily.temperature_2m_max[0]) + "° / " + Math.round(root.daily.temperature_2m_min[0]) + "°" : ""
                }
                Stat {
                    unit: card.u; tint: pal.subtext; fontFamily: pal.font
                    iconName: "weather-clear"
                    value: root.daily ? root.timeOf(root.daily.sunrise[0]) + " – " + root.timeOf(root.daily.sunset[0]) : ""
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.MiddleButton
            onClicked: root.refresh()
        }
    }
}
