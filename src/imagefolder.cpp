#include "imagefolder.h"
#include "formats.h"

#include <QCollator>
#include <QDir>
#include <QFileInfo>
#include <algorithm>

namespace {

QString toLocalPath(const QString &pathOrUrl)
{
    const QUrl url = QUrl::fromUserInput(pathOrUrl, QDir::currentPath(), QUrl::AssumeLocalFile);
    return url.isLocalFile() ? QFileInfo(url.toLocalFile()).absoluteFilePath() : QString();
}

} // namespace

ImageFolder::ImageFolder(QObject *parent)
    : QObject(parent)
{
    // Várias mudanças seguidas na pasta (ex.: copiando 100 fotos) viram uma releitura só
    m_rescanTimer.setSingleShot(true);
    m_rescanTimer.setInterval(300);
    connect(&m_rescanTimer, &QTimer::timeout, this, &ImageFolder::rescan);
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, [this] { m_rescanTimer.start(); });
}

QString ImageFolder::currentPath() const
{
    if (m_index < 0 || m_index >= m_files.size())
        return QString();
    return QDir(m_dir).filePath(m_files.at(m_index));
}

QUrl ImageFolder::currentUrl() const
{
    const QString p = currentPath();
    return p.isEmpty() ? QUrl() : QUrl::fromLocalFile(p);
}

QString ImageFolder::currentName() const
{
    return (m_index >= 0 && m_index < m_files.size()) ? m_files.at(m_index) : QString();
}

QUrl ImageFolder::nextUrl() const
{
    if (m_files.size() < 2 || m_index < 0)
        return QUrl();
    const int n = (m_index + 1) % int(m_files.size());
    return QUrl::fromLocalFile(QDir(m_dir).filePath(m_files.at(n)));
}

// Compara nomes "como gente": números pelo valor (2 < 10), letras sem diferenciar maiúsculas.
// Feito à mão porque o modo numérico do QCollator depende do idioma do sistema e às vezes não funciona.
static int naturalCompare(const QString &a, const QString &b, const QCollator &collator)
{
    qsizetype i = 0, j = 0;
    while (i < a.size() && j < b.size()) {
        const bool da = a.at(i).isDigit(), db = b.at(j).isDigit();
        if (da && db) {
            qsizetype si = i, sj = j;
            while (si < a.size() && a.at(si) == QLatin1Char('0')) ++si;   // ignora zeros à esquerda
            while (sj < b.size() && b.at(sj) == QLatin1Char('0')) ++sj;
            qsizetype ei = si, ej = sj;
            while (ei < a.size() && a.at(ei).isDigit()) ++ei;
            while (ej < b.size() && b.at(ej).isDigit()) ++ej;
            const qsizetype la = ei - si, lb = ej - sj;
            if (la != lb)
                return la < lb ? -1 : 1;                                   // menos dígitos = número menor
            const int c = QStringView(a).mid(si, la).compare(QStringView(b).mid(sj, lb));
            if (c != 0)
                return c;
            i = ei;
            j = ej;
        } else {
            qsizetype ei = i, ej = j;
            while (ei < a.size() && !a.at(ei).isDigit()) ++ei;
            while (ej < b.size() && !b.at(ej).isDigit()) ++ej;
            const int c = collator.compare(QStringView(a).mid(i, ei - i), QStringView(b).mid(j, ej - j));
            if (c != 0)
                return c;
            i = ei;
            j = ej;
        }
    }
    return (i < a.size()) - (j < b.size());
}

void ImageFolder::naturalSort(QStringList &names)
{
    QCollator collator;
    collator.setCaseSensitivity(Qt::CaseInsensitive);
    std::sort(names.begin(), names.end(), [&collator](const QString &a, const QString &b) {
        const int c = naturalCompare(a, b, collator);
        return c != 0 ? c < 0 : a < b;   // empate (ex.: "A.jpg" e "a.jpg"): ordem estável
    });
}

QStringList ImageFolder::scan(const QString &dir)
{
    QStringList names;
    const QFileInfoList entries = QDir(dir).entryInfoList(QDir::Files | QDir::Readable | QDir::NoDotAndDotDot);
    for (const QFileInfo &fi : entries)
        if (Formats::suffixes().contains(fi.suffix().toLower()))
            names << fi.fileName();
    naturalSort(names);
    return names;
}

bool ImageFolder::open(const QString &pathOrUrl)
{
    const QString path = toLocalPath(pathOrUrl);
    if (path.isEmpty())
        return false;

    const QFileInfo fi(path);
    QString dir;
    QString name;
    QStringList files;

    if (fi.isDir()) {
        dir = fi.absoluteFilePath();
        files = scan(dir);
        if (files.isEmpty())
            return false;
        name = files.first();
    } else {
        if (!Formats::isSupported(path, false))
            return false;
        dir = fi.absolutePath();
        name = fi.fileName();
        files = scan(dir);
        if (!files.contains(name)) {       // imagem sem extensão conhecida: entra na lista mesmo assim
            files << name;
            naturalSort(files);
        }
    }

    m_dir = dir;
    m_files = files;
    m_index = int(m_files.indexOf(name));
    watch(dir);
    emit currentChanged();
    return true;
}

bool ImageFolder::openUrls(const QList<QUrl> &urls)
{
    for (const QUrl &u : urls)
        if (u.isLocalFile() && open(u.toLocalFile()))
            return true;
    return false;
}

void ImageFolder::setIndex(int index)
{
    if (m_files.isEmpty())
        return;
    index = std::clamp(index, 0, int(m_files.size()) - 1);
    if (index == m_index)
        return;
    m_index = index;
    emit currentChanged();
}

void ImageFolder::next(bool wrap)
{
    if (m_files.isEmpty())
        return;
    if (m_index + 1 < m_files.size())
        setIndex(m_index + 1);
    else if (wrap)
        setIndex(0);
}

void ImageFolder::previous(bool wrap)
{
    if (m_files.isEmpty())
        return;
    if (m_index > 0)
        setIndex(m_index - 1);
    else if (wrap)
        setIndex(int(m_files.size()) - 1);
}

void ImageFolder::first() { setIndex(0); }
void ImageFolder::last() { setIndex(int(m_files.size()) - 1); }

void ImageFolder::clear()
{
    watch(QString());
    m_dir.clear();
    m_files.clear();
    m_index = -1;
    emit currentChanged();
}

void ImageFolder::watch(const QString &dir)
{
    const QStringList watched = m_watcher.directories();
    if (watched.size() == 1 && watched.first() == dir)
        return;
    if (!watched.isEmpty())
        m_watcher.removePaths(watched);
    if (!dir.isEmpty())
        m_watcher.addPath(dir);
}

void ImageFolder::rescan()
{
    if (m_dir.isEmpty())
        return;

    const QString current = currentName();
    QStringList files = scan(m_dir);
    // Mantém na lista uma imagem sem extensão que foi aberta diretamente, se ela ainda existir
    if (!current.isEmpty() && !files.contains(current) && QFileInfo::exists(QDir(m_dir).filePath(current))
        && Formats::isSupported(QDir(m_dir).filePath(current), false)) {
        files << current;
        naturalSort(files);
    }

    if (files == m_files)
        return;

    const int oldIndex = m_index;
    m_files = files;
    if (m_files.isEmpty()) {
        m_index = -1;
        emit currentChanged();
        emit folderEmptied();
        return;
    }
    int idx = int(m_files.indexOf(current));
    if (idx < 0)                              // a imagem aberta sumiu: mostra a que ficou no lugar dela
        idx = std::clamp(oldIndex, 0, int(m_files.size()) - 1);
    m_index = idx;
    emit currentChanged();
}
