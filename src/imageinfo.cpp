#include "imageinfo.h"
#include "exif.h"

#include <QDateTime>
#include <QFileInfo>
#include <QImageReader>
#include <QLocale>
#include <QVariantMap>
#include <cmath>

namespace {

QString prettyFormat(const QByteArray &fmt)
{
    const QByteArray f = fmt.toLower();
    if (f == "jpg" || f == "jpeg") return QStringLiteral("JPEG");
    if (f == "svgz" || f == "svg") return QStringLiteral("SVG");
    if (f == "tif" || f == "tiff") return QStringLiteral("TIFF");
    if (f == "webp") return QStringLiteral("WebP");
    return QString::fromLatin1(f.toUpper());
}

QVariantMap row(const QString &label, const QString &value)
{
    return QVariantMap{{QStringLiteral("label"), label}, {QStringLiteral("value"), value}};
}

QString exposureText(double s)
{
    if (s >= 1.0 || s <= 0)
        return QStringLiteral("%1 s").arg(QLocale().toString(s, 'g', 3));
    return QStringLiteral("1/%1 s").arg(qRound(1.0 / s));
}

} // namespace

ImageInfo::ImageInfo(QObject *parent)
    : QObject(parent)
{
}

void ImageInfo::setPath(const QString &path)
{
    if (path == m_path)
        return;
    m_path = path;
    emit pathChanged();
    load();
}

void ImageInfo::load()
{
    m_valid = false;
    m_width = m_height = 0;
    m_vector = m_animated = m_tooLarge = false;
    m_format.clear();
    m_error.clear();
    m_details.clear();
    m_detailsReady = false;

    if (!m_path.isEmpty()) {
        QImageReader reader(m_path);
        reader.setAutoTransform(true);
        QSize size = reader.size();
        if (!reader.canRead() || !size.isValid() || size.isEmpty()) {
            m_error = tr("O arquivo pode estar corrompido ou em um formato que o PImage não abre.");
        } else {
            if (reader.transformation() & QImageIOHandler::TransformationRotate90)
                size.transpose();
            m_width = size.width();
            m_height = size.height();
            m_format = prettyFormat(reader.format());
            m_vector = m_format == QLatin1String("SVG");
            m_animated = reader.supportsAnimation() && reader.imageCount() > 1;
            const double mb = double(m_width) * m_height * 4.0 / (1024.0 * 1024.0);
            m_tooLarge = !m_vector && mb > kAllocationLimitMB;
            m_valid = true;
        }
    }
    emit changed();
}

QVariantList ImageInfo::details()
{
    if (m_detailsReady || m_path.isEmpty())
        return m_details;
    m_detailsReady = true;

    const QLocale locale;
    const QFileInfo fi(m_path);

    m_details << row(tr("Nome"), fi.fileName());
    if (!m_format.isEmpty())
        m_details << row(tr("Formato"), m_animated ? tr("%1 animado").arg(m_format) : m_format);
    if (m_valid)
        m_details << row(tr("Dimensões"), tr("%1 × %2 pixels").arg(m_width).arg(m_height));
    m_details << row(tr("Tamanho"), locale.formattedDataSize(fi.size()));

    const QDateTime born = fi.birthTime();
    if (born.isValid())
        m_details << row(tr("Criado em"), locale.toString(born, QLocale::ShortFormat));
    m_details << row(tr("Modificado em"), locale.toString(fi.lastModified(), QLocale::ShortFormat));

    // EXIF (fotos de câmera e celular)
    const Exif::Data ex = Exif::read(m_path);
    if (!ex.dateTaken.isEmpty()) {
        const QDateTime taken = QDateTime::fromString(ex.dateTaken, QStringLiteral("yyyy:MM:dd HH:mm:ss"));
        m_details << row(tr("Data da foto"),
                         taken.isValid() ? locale.toString(taken, QLocale::ShortFormat) : ex.dateTaken);
    }
    QString camera = ex.model;
    if (!ex.make.isEmpty() && !ex.model.startsWith(ex.make.section(QLatin1Char(' '), 0, 0), Qt::CaseInsensitive))
        camera = (ex.make + QLatin1Char(' ') + ex.model).trimmed();
    if (!camera.isEmpty())
        m_details << row(tr("Câmera"), camera);
    if (!ex.lens.isEmpty())
        m_details << row(tr("Lente"), ex.lens);

    QStringList shot;
    if (ex.fNumber > 0)
        shot << QStringLiteral("f/%1").arg(locale.toString(ex.fNumber, 'g', 3));
    if (ex.exposure > 0)
        shot << exposureText(ex.exposure);
    if (ex.iso > 0)
        shot << QStringLiteral("ISO %1").arg(ex.iso);
    if (ex.focalLength > 0)
        shot << QStringLiteral("%1 mm").arg(locale.toString(ex.focalLength, 'g', 4));
    if (!shot.isEmpty())
        m_details << row(tr("Ajustes"), shot.join(QStringLiteral("  ·  ")));

    m_details << row(tr("Pasta"), fi.absolutePath());
    return m_details;
}
