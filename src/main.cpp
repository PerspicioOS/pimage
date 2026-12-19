#include <QApplication>
#include <QCommandLineParser>
#include <QDir>
#include <QIcon>
#include <QImageReader>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QUrl>

#include "imageinfo.h"

int main(int argc, char *argv[])
{
    // QApplication (e não QGuiApplication) só para o "Abrir imagem…" usar o diálogo nativo do KDE.
    // O visual continua todo no nosso QML.
    QApplication app(argc, argv);
    app.setApplicationName("Iris");
    app.setOrganizationName("Perspicio");
    app.setApplicationDisplayName("Iris");
    app.setApplicationVersion(QStringLiteral(IRIS_VERSION));
    QGuiApplication::setDesktopFileName(QStringLiteral("iris"));
    app.setWindowIcon(QIcon::fromTheme(QStringLiteral("iris")));

    QCommandLineParser parser;
    parser.setApplicationDescription(QStringLiteral("Iris - visualizador de imagens do Perspicio OS"));
    parser.addHelpOption();
    parser.addVersionOption();
    parser.addPositionalArgument(QStringLiteral("imagem"),
                                 QStringLiteral("Imagem (ou pasta) a abrir."),
                                 QStringLiteral("[imagem]"));
    parser.process(app);

    // Aceita caminhos e endereços file:// (é assim que outros apps pedem)
    QString startPath;
    const QStringList args = parser.positionalArguments();
    if (!args.isEmpty()) {
        const QUrl url = QUrl::fromUserInput(args.first(), QDir::currentPath(), QUrl::AssumeLocalFile);
        if (url.isLocalFile())
            startPath = url.toLocalFile();
    }

    // Uma imagem pode usar no máximo esta memória ao ser aberta (protege contra arquivos gigantes ou forjados)
    QImageReader::setAllocationLimit(ImageInfo::kAllocationLimitMB);

    // Estilo "Basic": o mais leve, e deixa o visual todo por conta do nosso QML (igual ao Fine).
    QQuickStyle::setStyle("Basic");

    if (QIcon::themeName().isEmpty())
        QIcon::setThemeName("breeze");
    QIcon::setFallbackThemeName("hicolor");

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("startPath"), startPath);

    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
                     &app, [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);

    engine.loadFromModule("Iris", "Main");
    return app.exec();
}
