#pragma once
#include <QString>
#include <QStringList>

// Formatos de imagem que o Iris abre. Um lugar só para a lista de extensões e de tipos MIME.
namespace Formats {

// Extensões aceitas (minúsculas, sem ponto)
const QStringList &suffixes();

// Tipos MIME aceitos (os mesmos do iris.desktop)
const QStringList &mimeTypes();

// Filtro para o diálogo de abrir ("*.jpg *.png ...")
QString nameFilter();

// O arquivo é uma imagem que o Iris sabe abrir?
// quick = só pela extensão (rápido, usado ao listar a pasta);
// senão também olha o conteúdo (usado em arquivos abertos diretamente).
bool isSupported(const QString &path, bool quick);

} // namespace Formats
