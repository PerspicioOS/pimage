#pragma once
#include <QByteArray>
#include <QString>

class QIODevice;

// Leitura dos principais dados EXIF (câmera, lente, data da foto, exposição...).
// Só lê; nunca altera o arquivo. Feita para ser segura com arquivos estragados:
// toda posição é conferida antes de ser lida, e há limites de tamanho e de quantidade.
namespace Exif {

struct Data {
    QString make;              // fabricante da câmera
    QString model;             // modelo da câmera
    QString lens;              // lente
    QString dateTaken;         // "AAAA:MM:DD HH:MM:SS" como gravado na foto
    double exposure = 0;       // segundos
    double fNumber = 0;        // abertura (f/…)
    int iso = 0;
    double focalLength = 0;    // mm
    int orientation = 0;       // 1..8 (0 = não informado)

    bool isEmpty() const
    {
        return make.isEmpty() && model.isEmpty() && lens.isEmpty() && dateTaken.isEmpty()
               && exposure <= 0 && fNumber <= 0 && iso <= 0 && focalLength <= 0;
    }
};

// Acha o bloco EXIF (estrutura TIFF) dentro de um JPEG, PNG, WebP ou TIFF.
// Retorna vazio se o arquivo não tiver EXIF.
QByteArray extractBlock(QIODevice &file);

// Interpreta o bloco EXIF (começa com "II*\0" ou "MM\0*").
Data parse(const QByteArray &tiff);

// Atalho: abre o arquivo, acha e interpreta o EXIF.
Data read(const QString &path);

} // namespace Exif
