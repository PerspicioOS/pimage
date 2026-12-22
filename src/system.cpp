#include "system.h"
#include "formats.h"

#include <QDesktopServices>
#include <QFileInfo>
#include <QProcess>
#include <QStandardPaths>

SystemIntegration::SystemIntegration(QObject *parent)
    : QObject(parent)
{
}

QString SystemIntegration::nameFilter() const
{
    return tr("Imagens (%1)").arg(Formats::nameFilter());
}

QString SystemIntegration::version() const
{
    return QStringLiteral(PIMAGE_VERSION);
}

QUrl SystemIntegration::picturesUrl() const
{
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::PicturesLocation);
    return QUrl::fromLocalFile(QFileInfo(dir).isDir() ? dir
                                                      : QStandardPaths::writableLocation(QStandardPaths::HomeLocation));
}

QString SystemIntegration::folderOf(const QString &path) const
{
    return path.isEmpty() ? QString() : QFileInfo(path).absolutePath();
}

bool SystemIntegration::openFolder(const QString &folder)
{
    if (folder.isEmpty() || !QFileInfo(folder).isDir())
        return false;
    return QDesktopServices::openUrl(QUrl::fromLocalFile(folder));
}

bool SystemIntegration::isDefaultViewer() const
{
    const QString xdgMime = QStandardPaths::findExecutable(QStringLiteral("xdg-mime"));
    if (xdgMime.isEmpty())
        return false;
    for (const char *mime : {"image/jpeg", "image/png"}) {
        QProcess p;
        p.start(xdgMime, {QStringLiteral("query"), QStringLiteral("default"), QString::fromLatin1(mime)});
        if (!p.waitForFinished(2000))
            return false;
        if (QString::fromUtf8(p.readAllStandardOutput()).trimmed() != QLatin1String(kDesktopId))
            return false;
    }
    return true;
}

bool SystemIntegration::setAsDefaultViewer()
{
    const QString xdgMime = QStandardPaths::findExecutable(QStringLiteral("xdg-mime"));
    if (xdgMime.isEmpty())
        return false;
    QStringList args{QStringLiteral("default"), QString::fromLatin1(kDesktopId)};
    args << Formats::mimeTypes();
    return QProcess::execute(xdgMime, args) == 0;
}
