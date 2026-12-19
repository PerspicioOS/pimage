#pragma once
#include <QObject>
#include <QPointer>
#include <QTimer>
#include <QWindow>
#include <QtQml/qqmlregistration.h>

// Fundo desfocado ("vidro fosco") atrás da janela, usando o efeito de desfoque do KWin (KDE).
// Sem o KDE/KWin, nada acontece e o QML usa um fundo mais firme.
class WindowBlur : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QWindow *window READ window WRITE setWindow NOTIFY windowChanged)
    Q_PROPERTY(int radius READ radius WRITE setRadius NOTIFY radiusChanged)   // cantos (0 = quadrado)
    Q_PROPERTY(bool available READ available NOTIFY availableChanged)

public:
    explicit WindowBlur(QObject *parent = nullptr);

    QWindow *window() const { return m_window; }
    void setWindow(QWindow *window);

    int radius() const { return m_radius; }
    void setRadius(int radius);

    bool available() const { return m_available; }

signals:
    void windowChanged();
    void radiusChanged();
    void availableChanged();

private:
    void schedule();
    void apply();

    QPointer<QWindow> m_window;
    int m_radius = 0;
    bool m_available = false;
    QTimer m_timer;
};
