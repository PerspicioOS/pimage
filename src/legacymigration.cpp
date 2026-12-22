#include "legacymigration.h"

#include <QDir>
#include <QFile>
#include <QSaveFile>
#include <QStandardPaths>

namespace {

constexpr char kOldDesktopId[] = "iris.desktop";
constexpr char kNewDesktopId[] = "pimage.desktop";

void updateMimeappsList(const QString &path)
{
    QFile in(path);
    if (!in.open(QIODevice::ReadOnly))
        return;
    const QByteArray original = in.readAll();
    in.close();
    if (!original.contains(kOldDesktopId))
        return;

    QByteArrayList lines = original.split('\n');
    for (QByteArray &line : lines) {
        const qsizetype eq = line.indexOf('=');
        if (eq < 0 || line.startsWith('#') || !line.contains(kOldDesktopId))
            continue;
        QByteArrayList out;
        for (const QByteArray &id : line.mid(eq + 1).split(';')) {
            const QByteArray t = id.trimmed();
            const QByteArray n = t == kOldDesktopId ? QByteArray(kNewDesktopId) : id;
            if (n.trimmed() != kNewDesktopId || !out.contains(n))
                out << n;                   // o novo aparece uma vez só, na posição mais alta
        }
        line = line.left(eq + 1) + out.join(';');
    }
    const QByteArray updated = lines.join('\n');
    if (updated == original)
        return;
    QSaveFile f(path);                      // gravação atômica: ou troca tudo, ou nada
    if (!f.open(QIODevice::WriteOnly) || f.write(updated) != updated.size() || !f.commit())
        qWarning("PImage: não foi possível atualizar %s", qPrintable(path));
}

}   // namespace

namespace LegacyMigration {

void fileAssociations()
{
    const QStringList dirs{
        QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation),
        QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + QStringLiteral("/applications"),
    };
    for (const QString &dir : dirs)
        for (const QString &name : QDir(dir).entryList({QStringLiteral("*mimeapps.list")}, QDir::Files))
            updateMimeappsList(dir + QLatin1Char('/') + name);
}

}   // namespace LegacyMigration
