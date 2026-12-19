#include "windowblur.h"

#include <QRegion>
#include <cmath>

#ifdef HAVE_KWINDOWSYSTEM
#include <KWindowEffects>
#endif

namespace {

// Região com cantos arredondados (para o desfoque não "vazar" nos cantos transparentes)
QRegion roundedRegion(const QSize &size, int radius)
{
    const int w = size.width();
    const int h = size.height();
    const int r = qMin(radius, qMin(w, h) / 2);
    if (r <= 0)
        return QRegion(0, 0, w, h);

    QRegion region(0, r, w, h - 2 * r);   // miolo
    for (int y = 0; y < r; ++y) {
        // círculo de raio r centrado em (r, r): quanto a linha y "entra" a partir da borda
        const double dy = r - (y + 0.5);
        const double dx = std::sqrt(double(r) * r - dy * dy);
        const int inset = int(std::ceil(r - dx));
        const int width = w - 2 * inset;
        if (width <= 0)
            continue;
        region += QRect(inset, y, width, 1);              // linha de cima
        region += QRect(inset, h - 1 - y, width, 1);      // linha de baixo
    }
    return region;
}

} // namespace

WindowBlur::WindowBlur(QObject *parent)
    : QObject(parent)
{
    m_timer.setSingleShot(true);
    m_timer.setInterval(40);
    connect(&m_timer, &QTimer::timeout, this, &WindowBlur::apply);
}

void WindowBlur::setWindow(QWindow *window)
{
    if (m_window == window)
        return;

    if (m_window)
        m_window->disconnect(this);
    m_window = window;

    if (m_window) {
        connect(m_window, &QWindow::widthChanged, this, &WindowBlur::schedule);
        connect(m_window, &QWindow::heightChanged, this, &WindowBlur::schedule);
        connect(m_window, &QWindow::visibleChanged, this, &WindowBlur::schedule);
        connect(m_window, &QWindow::visibilityChanged, this, &WindowBlur::schedule);
    }
    emit windowChanged();
    schedule();
}

void WindowBlur::setRadius(int radius)
{
    if (m_radius == radius)
        return;
    m_radius = radius;
    emit radiusChanged();
    schedule();
}

void WindowBlur::schedule()
{
    m_timer.start();
}

void WindowBlur::apply()
{
#ifdef HAVE_KWINDOWSYSTEM
    if (!m_window || !m_window->isVisible())
        return;

    const bool available = KWindowEffects::isEffectAvailable(KWindowEffects::Effect::BlurBehind);
    if (available != m_available) {
        m_available = available;
        emit availableChanged();
    }
    if (!available)
        return;

    KWindowEffects::enableBlurBehind(m_window, true, roundedRegion(m_window->size(), m_radius));
#else
    Q_UNUSED(roundedRegion)
#endif
}
