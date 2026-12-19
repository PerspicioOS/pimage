#pragma once
#include <QObject>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

// Dados de uma imagem: tamanho em pixels (já na orientação certa), formato, datas e EXIF.
// Lê só o cabeçalho do arquivo, então é rápido mesmo com fotos grandes.
class ImageInfo : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString path READ path WRITE setPath NOTIFY pathChanged)
    Q_PROPERTY(bool valid READ valid NOTIFY changed)
    Q_PROPERTY(int width READ width NOTIFY changed)          // como aparece na tela (EXIF aplicado)
    Q_PROPERTY(int height READ height NOTIFY changed)
    Q_PROPERTY(bool vector READ vector NOTIFY changed)       // SVG
    Q_PROPERTY(bool animated READ animated NOTIFY changed)   // GIF/WebP com mais de um quadro
    Q_PROPERTY(bool tooLarge READ tooLarge NOTIFY changed)   // passa do limite de memória
    Q_PROPERTY(QString formatName READ formatName NOTIFY changed)
    Q_PROPERTY(QString errorString READ errorString NOTIFY changed)
    // [{label, value}] prontos para mostrar no painel de informações
    Q_PROPERTY(QVariantList details READ details NOTIFY changed)

public:
    explicit ImageInfo(QObject *parent = nullptr);

    QString path() const { return m_path; }
    void setPath(const QString &path);

    bool valid() const { return m_valid; }
    int width() const { return m_width; }
    int height() const { return m_height; }
    bool vector() const { return m_vector; }
    bool animated() const { return m_animated; }
    bool tooLarge() const { return m_tooLarge; }
    QString formatName() const { return m_format; }
    QString errorString() const { return m_error; }
    QVariantList details();

    // Limite de memória para abrir uma imagem (em MB). Também vale para o leitor do Qt.
    static constexpr int kAllocationLimitMB = 512;

signals:
    void pathChanged();
    void changed();

private:
    void load();

    QString m_path;
    bool m_valid = false;
    int m_width = 0;
    int m_height = 0;
    bool m_vector = false;
    bool m_animated = false;
    bool m_tooLarge = false;
    QString m_format;
    QString m_error;
    QVariantList m_details;
    bool m_detailsReady = false;
};
