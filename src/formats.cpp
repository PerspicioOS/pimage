#include "formats.h"

#include <QFileInfo>
#include <QMimeDatabase>

namespace Formats {

const QStringList &suffixes()
{
    static const QStringList list = {
        QStringLiteral("jpg"), QStringLiteral("jpeg"), QStringLiteral("jpe"), QStringLiteral("jfif"),
        QStringLiteral("png"), QStringLiteral("webp"), QStringLiteral("bmp"), QStringLiteral("dib"),
        QStringLiteral("gif"), QStringLiteral("tif"), QStringLiteral("tiff"),
        QStringLiteral("svg"), QStringLiteral("svgz"),
    };
    return list;
}

const QStringList &mimeTypes()
{
    static const QStringList list = {
        QStringLiteral("image/jpeg"), QStringLiteral("image/png"), QStringLiteral("image/webp"),
        QStringLiteral("image/bmp"), QStringLiteral("image/x-bmp"), QStringLiteral("image/gif"),
        QStringLiteral("image/tiff"), QStringLiteral("image/svg+xml"),
        QStringLiteral("image/svg+xml-compressed"),
    };
    return list;
}

QString nameFilter()
{
    QStringList globs;
    for (const QString &s : suffixes())
        globs << QStringLiteral("*.") + s;
    return globs.join(QLatin1Char(' '));
}

bool isSupported(const QString &path, bool quick)
{
    const QFileInfo fi(path);
    if (!fi.isFile())
        return false;
    if (suffixes().contains(fi.suffix().toLower()))
        return true;
    if (quick)
        return false;
    // Sem extensão conhecida: confere pelo conteúdo
    const QMimeType mime = QMimeDatabase().mimeTypeForFile(fi);
    for (const QString &m : mimeTypes())
        if (mime.inherits(m))
            return true;
    return false;
}

} // namespace Formats
