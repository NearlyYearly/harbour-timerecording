// SPDX-License-Identifier: GPL-3.0-or-later
// harbour-timerecord-background: the program of the optional add-on (D-037). It runs the app's
// reminders while the app is closed: a systemd user unit starts it inside the app's sandbox,
// and it loads qml/background/Background.qml from the app without a window.
#include <QDebug>
#include <QGuiApplication>
#include <QLocale>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QTranslator>
#include <QUrl>

static const QString AppDir = QStringLiteral("/usr/share/harbour-timerecord");

int main(int argc, char *argv[])
{
    // No window and no compositor connection at all: a process that never connects to the
    // compositor cannot take the home screen down when it exits (sailfish-rag,
    // lipstick_window_teardown_crash).
    qputenv("QT_QPA_PLATFORM", "minimal");
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("org.timerecord"));
    app.setApplicationName(QStringLiteral("harbour-timerecord"));

    // The app's catalogue, found as libsailfishapp finds it: the language first, then the default.
    QTranslator translator;
    const QString translations = AppDir + QStringLiteral("/translations");
    if (translator.load(QLocale(), QStringLiteral("harbour-timerecord"), QStringLiteral("-"), translations)
            || translator.load(QStringLiteral("harbour-timerecord"), translations))
        app.installTranslator(&translator);

    QQmlEngine engine;
    QObject::connect(&engine, &QQmlEngine::quit, &app, &QGuiApplication::quit);
    QQmlComponent component(&engine, QUrl::fromLocalFile(AppDir + QStringLiteral("/qml/background/Background.qml")));
    QObject *root = component.create();
    if (!root) {
        qWarning() << component.errors();
        return 1;
    }
    const int code = app.exec();
    delete root;
    return code;
}
