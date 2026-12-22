#pragma once
#include <QObject>
#include <QStringList>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

// Ligações com o resto do sistema: abrir a pasta no gerenciador de arquivos,
// e tornar o PImage o visualizador padrão (só quando o usuário pede).
class SystemIntegration : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString nameFilter READ nameFilter CONSTANT)
    Q_PROPERTY(QString version READ version CONSTANT)
    Q_PROPERTY(QUrl picturesUrl READ picturesUrl CONSTANT)

public:
    explicit SystemIntegration(QObject *parent = nullptr);

    QString nameFilter() const;
    QString version() const;
    QUrl picturesUrl() const;

    // Abre a pasta no gerenciador de arquivos padrão (no Perspicio, o Fine)
    Q_INVOKABLE bool openFolder(const QString &folder);
    Q_INVOKABLE QString folderOf(const QString &path) const;
    Q_INVOKABLE QUrl fileUrl(const QString &path) const { return QUrl::fromLocalFile(path); }

    // O PImage já é o padrão para fotos (JPEG e PNG)?
    Q_INVOKABLE bool isDefaultViewer() const;
    // Torna o PImage o padrão para todos os formatos que ele abre (xdg-mime). Só para este usuário.
    Q_INVOKABLE bool setAsDefaultViewer();

    static constexpr const char *kDesktopId = "pimage.desktop";
};
