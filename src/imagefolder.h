#pragma once
#include <QFileSystemWatcher>
#include <QObject>
#include <QStringList>
#include <QTimer>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

// As imagens da pasta da imagem aberta, em ordem natural de nome ("foto2" antes de "foto10").
// Acompanha a pasta: se aparecerem ou sumirem arquivos, a lista se atualiza sozinha.
class ImageFolder : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString currentPath READ currentPath NOTIFY currentChanged)
    Q_PROPERTY(QUrl currentUrl READ currentUrl NOTIFY currentChanged)
    Q_PROPERTY(QString currentName READ currentName NOTIFY currentChanged)
    Q_PROPERTY(QString folderPath READ folderPath NOTIFY currentChanged)
    Q_PROPERTY(QUrl nextUrl READ nextUrl NOTIFY currentChanged)
    Q_PROPERTY(int index READ index NOTIFY currentChanged)
    Q_PROPERTY(int count READ count NOTIFY currentChanged)

public:
    explicit ImageFolder(QObject *parent = nullptr);

    QString currentPath() const;
    QUrl currentUrl() const;
    QString currentName() const;
    QString folderPath() const { return m_dir; }
    QUrl nextUrl() const;
    int index() const { return m_index; }
    int count() const { return int(m_files.size()); }

    // Abre um arquivo (mostra a pasta dele) ou uma pasta (mostra a primeira imagem).
    // Aceita caminhos e endereços file://. Retorna falso se não houver imagem para mostrar.
    Q_INVOKABLE bool open(const QString &pathOrUrl);
    Q_INVOKABLE bool openUrls(const QList<QUrl> &urls);

    Q_INVOKABLE void next(bool wrap = false);
    Q_INVOKABLE void previous(bool wrap = false);
    Q_INVOKABLE void first();
    Q_INVOKABLE void last();
    Q_INVOKABLE void clear();

    // Ordena como um gerenciador de arquivos: sem diferenciar maiúsculas, números em ordem natural
    static void naturalSort(QStringList &names);
    // Lista as imagens suportadas de uma pasta (só nomes, já ordenados)
    static QStringList scan(const QString &dir);

signals:
    void currentChanged();
    // A imagem aberta foi apagada ou movida, e não sobrou nenhuma na pasta
    void folderEmptied();

private:
    void setIndex(int index);
    void rescan();
    void watch(const QString &dir);

    QString m_dir;
    QStringList m_files;     // nomes dentro de m_dir
    int m_index = -1;
    QFileSystemWatcher m_watcher;
    QTimer m_rescanTimer;
};
