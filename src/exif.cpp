#include "exif.h"

#include <QFile>
#include <QSet>

namespace Exif {

namespace {

constexpr qint64 kMaxBlock = 1 << 20;            // EXIF maior que 1 MB não é lido
constexpr qint64 kMaxTiffWhole = 32 << 20;       // arquivo TIFF até 32 MB é lido inteiro
constexpr int kMaxEntries = 512;                 // entradas por diretório
constexpr int kMaxSegments = 64;                 // segmentos/pedaços percorridos no máximo

quint16 be16(const uchar *p) { return quint16((p[0] << 8) | p[1]); }
quint32 be32(const uchar *p) { return (quint32(p[0]) << 24) | (quint32(p[1]) << 16) | (quint32(p[2]) << 8) | p[3]; }
quint32 le32(const uchar *p) { return (quint32(p[3]) << 24) | (quint32(p[2]) << 16) | (quint32(p[1]) << 8) | p[0]; }

bool readExact(QIODevice &f, char *buf, qint64 len) { return f.read(buf, len) == len; }

QByteArray stripExifPrefix(QByteArray block)
{
    if (block.startsWith(QByteArrayLiteral("Exif\0\0")))
        block.remove(0, 6);
    return block;
}

QByteArray fromJpeg(QIODevice &f)
{
    // depois do FF D8: segmentos FF xx + tamanho (2 bytes, conta ele mesmo)
    for (int i = 0; i < kMaxSegments; ++i) {
        uchar h[4];
        if (!readExact(f, reinterpret_cast<char *>(h), 2))
            return {};
        if (h[0] != 0xFF)
            return {};
        uchar marker = h[1];
        while (marker == 0xFF) {                         // bytes de preenchimento
            if (!readExact(f, reinterpret_cast<char *>(&marker), 1))
                return {};
        }
        if (marker == 0xD9 || marker == 0xDA)            // fim da imagem / início dos dados
            return {};
        if ((marker >= 0xD0 && marker <= 0xD7) || marker == 0x01)
            continue;                                    // marcadores sem tamanho
        if (!readExact(f, reinterpret_cast<char *>(h + 2), 2))
            return {};
        const int len = be16(h + 2);
        if (len < 2)
            return {};
        const qint64 payload = len - 2;
        if (marker == 0xE1 && payload > 6) {
            QByteArray data = f.read(payload);
            if (data.size() != payload)
                return {};
            if (data.startsWith(QByteArrayLiteral("Exif\0\0")))
                return data.mid(6);
            continue;                                    // APP1 de outro tipo (ex.: XMP)
        }
        if (f.pos() + payload > f.size() || !f.seek(f.pos() + payload))
            return {};
    }
    return {};
}

QByteArray fromPng(QIODevice &f)
{
    if (!f.seek(8))
        return {};
    for (int i = 0; i < kMaxSegments * 4; ++i) {
        uchar h[8];
        if (!readExact(f, reinterpret_cast<char *>(h), 8))
            return {};
        const quint32 len = be32(h);
        const QByteArray type(reinterpret_cast<const char *>(h + 4), 4);
        if (type == "eXIf") {
            if (len > kMaxBlock)
                return {};
            QByteArray data = f.read(len);
            return data.size() == qint64(len) ? stripExifPrefix(data) : QByteArray();
        }
        if (type == "IDAT" || type == "IEND")            // no PNG o eXIf vem antes dos dados
            return {};
        const qint64 nextPos = f.pos() + qint64(len) + 4;   // dados + CRC
        if (nextPos > f.size() || !f.seek(nextPos))
            return {};
    }
    return {};
}

QByteArray fromWebp(QIODevice &f)
{
    if (!f.seek(12))
        return {};
    for (int i = 0; i < kMaxSegments; ++i) {
        uchar h[8];
        if (!readExact(f, reinterpret_cast<char *>(h), 8))
            return {};
        const QByteArray type(reinterpret_cast<const char *>(h), 4);
        const quint32 len = le32(h + 4);
        if (type == "EXIF") {
            if (len > kMaxBlock)
                return {};
            QByteArray data = f.read(len);
            return data.size() == qint64(len) ? stripExifPrefix(data) : QByteArray();
        }
        const qint64 nextPos = f.pos() + qint64(len) + (len & 1);   // pedaços têm tamanho par
        if (nextPos > f.size() || !f.seek(nextPos))
            return {};
    }
    return {};
}

// ---------- Leitura da estrutura TIFF ----------

class Reader
{
public:
    explicit Reader(const QByteArray &d) : m_d(reinterpret_cast<const uchar *>(d.constData())), m_size(d.size())
    {
        if (m_size >= 8 && m_d[0] == 'I' && m_d[1] == 'I')
            m_le = true;
        else if (m_size >= 8 && m_d[0] == 'M' && m_d[1] == 'M')
            m_le = false;
        else
            m_size = 0;                                  // não é TIFF: nada será lido
        if (m_size && u16(2) != 42)
            m_size = 0;
    }

    bool ok() const { return m_size > 0; }
    bool has(qint64 off, qint64 len) const { return off >= 0 && len >= 0 && off <= m_size && len <= m_size - off; }

    quint16 u16(qint64 off) const
    {
        if (!has(off, 2)) return 0;
        const uchar *p = m_d + off;
        return m_le ? quint16(p[0] | (p[1] << 8)) : quint16((p[0] << 8) | p[1]);
    }
    quint32 u32(qint64 off) const
    {
        if (!has(off, 4)) return 0;
        const uchar *p = m_d + off;
        return m_le ? le32(p) : be32(p);
    }

    struct Entry {
        quint16 tag = 0;
        quint16 type = 0;
        quint32 count = 0;
        qint64 valueOffset = -1;   // onde o valor está (dentro da entrada ou fora dela)
    };

    static int typeSize(quint16 type)
    {
        switch (type) {
        case 1: case 2: case 6: case 7: return 1;   // BYTE, ASCII, SBYTE, UNDEFINED
        case 3: case 8: return 2;                   // SHORT, SSHORT
        case 4: case 9: case 11: return 4;          // LONG, SLONG, FLOAT
        case 5: case 10: case 12: return 8;         // RATIONAL, SRATIONAL, DOUBLE
        default: return 0;
        }
    }

    QList<Entry> ifd(qint64 off) const
    {
        QList<Entry> out;
        if (!has(off, 2))
            return out;
        const int n = u16(off);
        if (n <= 0 || n > kMaxEntries || !has(off + 2, qint64(n) * 12))
            return out;
        for (int i = 0; i < n; ++i) {
            const qint64 e = off + 2 + qint64(i) * 12;
            Entry en;
            en.tag = u16(e);
            en.type = u16(e + 2);
            en.count = u32(e + 4);
            const int ts = typeSize(en.type);
            if (ts == 0 || en.count == 0 || en.count > kMaxBlock)
                continue;
            const qint64 total = qint64(ts) * en.count;
            en.valueOffset = total <= 4 ? e + 8 : qint64(u32(e + 8));
            if (!has(en.valueOffset, total))
                continue;
            out << en;
        }
        return out;
    }

    QString ascii(const Entry &e) const
    {
        if (e.type != 2 && e.type != 7)
            return {};
        QByteArray raw(reinterpret_cast<const char *>(m_d + e.valueOffset), int(e.count));
        const int nul = raw.indexOf('\0');
        if (nul >= 0)
            raw.truncate(nul);
        QString s = QString::fromUtf8(raw).trimmed();
        // descarta texto com caracteres de controle (sinal de dado estragado)
        for (const QChar c : s)
            if (c.category() == QChar::Other_Control)
                return {};
        return s.left(120);
    }

    double number(const Entry &e) const
    {
        switch (e.type) {
        case 3: return u16(e.valueOffset);
        case 4: return u32(e.valueOffset);
        case 8: return qint16(u16(e.valueOffset));
        case 9: return qint32(u32(e.valueOffset));
        case 5: {
            const quint32 num = u32(e.valueOffset), den = u32(e.valueOffset + 4);
            return den ? double(num) / den : 0.0;
        }
        case 10: {
            const qint32 num = qint32(u32(e.valueOffset)), den = qint32(u32(e.valueOffset + 4));
            return den ? double(num) / den : 0.0;
        }
        default: return 0.0;
        }
    }

private:
    const uchar *m_d;
    qint64 m_size;
    bool m_le = true;
};

} // namespace

QByteArray extractBlock(QIODevice &f)
{
    if (!f.isOpen() || !f.seek(0))
        return {};
    const QByteArray head = f.peek(16);
    if (head.size() < 12)
        return {};
    const auto *h = reinterpret_cast<const uchar *>(head.constData());

    if (h[0] == 0xFF && h[1] == 0xD8) {
        f.seek(2);
        return fromJpeg(f);
    }
    if (head.startsWith("\x89PNG\r\n\x1a\n"))
        return fromPng(f);
    if (head.startsWith("RIFF") && head.mid(8, 4) == "WEBP")
        return fromWebp(f);
    if (head.startsWith("II*\0") || head.startsWith(QByteArrayLiteral("MM\0*"))) {
        // No TIFF a própria imagem é a estrutura; o EXIF pode estar em qualquer lugar do arquivo
        const qint64 n = qMin(f.size(), f.size() <= kMaxTiffWhole ? kMaxTiffWhole : kMaxBlock);
        return f.read(n);
    }
    return {};
}

Data parse(const QByteArray &tiff)
{
    Data d;
    const Reader r(tiff);
    if (!r.ok())
        return d;

    QSet<qint64> visited;
    qint64 exifIfd = -1;

    const qint64 ifd0 = r.u32(4);
    visited.insert(ifd0);
    for (const Reader::Entry &e : r.ifd(ifd0)) {
        switch (e.tag) {
        case 0x010F: d.make = r.ascii(e); break;
        case 0x0110: d.model = r.ascii(e); break;
        case 0x0112: d.orientation = int(r.number(e)); break;
        case 0x0132: if (d.dateTaken.isEmpty()) d.dateTaken = r.ascii(e); break;
        case 0x8769: exifIfd = qint64(r.number(e)); break;
        default: break;
        }
    }

    if (exifIfd > 0 && !visited.contains(exifIfd)) {
        for (const Reader::Entry &e : r.ifd(exifIfd)) {
            switch (e.tag) {
            case 0x829A: d.exposure = r.number(e); break;
            case 0x829D: d.fNumber = r.number(e); break;
            case 0x8827: d.iso = int(r.number(e)); break;
            case 0x9003: { const QString s = r.ascii(e); if (!s.isEmpty()) d.dateTaken = s; break; }
            case 0x920A: d.focalLength = r.number(e); break;
            case 0xA434: d.lens = r.ascii(e); break;
            default: break;
            }
        }
    }

    // Valores absurdos são descartados
    if (d.exposure < 0 || d.exposure > 3600) d.exposure = 0;
    if (d.fNumber < 0 || d.fNumber > 1000) d.fNumber = 0;
    if (d.iso < 0 || d.iso > 10000000) d.iso = 0;
    if (d.focalLength < 0 || d.focalLength > 10000) d.focalLength = 0;
    if (d.orientation < 0 || d.orientation > 8) d.orientation = 0;
    return d;
}

Data read(const QString &path)
{
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly))
        return {};
    return parse(extractBlock(f));
}

} // namespace Exif
