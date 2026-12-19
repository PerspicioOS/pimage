cmake_minimum_required(VERSION 3.21)
project(Iris VERSION 0.1.1 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

# Widgets só para o diálogo "Abrir imagem…" nativo do KDE; a interface é toda em QML.
find_package(Qt6 6.7 REQUIRED COMPONENTS Core Gui Widgets Qml Quick QuickControls2)
include(GNUInstallDirs)

qt_standard_project_setup(REQUIRES 6.7)

qt_add_executable(iris src/main.cpp)

qt_add_qml_module(iris
    URI Iris
    VERSION 1.0
    SOURCES
        src/formats.h src/formats.cpp
        src/imagefolder.h src/imagefolder.cpp
        src/imageinfo.h src/imageinfo.cpp
        src/exif.h src/exif.cpp
        src/system.h src/system.cpp
    QML_FILES
        qml/Main.qml
        qml/ImageView.qml
        qml/InfoPanel.qml
        qml/NavButton.qml
)

qt_add_resources(iris icons
    PREFIX "/iris/icons"
    BASE "${CMAKE_CURRENT_SOURCE_DIR}/data/icons"
    FILES data/icons/iris.svg
)

target_link_libraries(iris PRIVATE
    Qt6::Core Qt6::Gui Qt6::Widgets Qt6::Qml Qt6::Quick Qt6::QuickControls2)

target_include_directories(iris PRIVATE src)

# A aparência (tema, janela Liquid Glass com desfoque do KWin, barra, botões, menus, diálogos,
# avisos) vem do módulo QML Perspicio.UI (pacote qml6-module-perspicio-ui), instalado no sistema.
# Aqui ficam só as partes do visualizador de imagens.

target_compile_definitions(iris PRIVATE IRIS_VERSION="${PROJECT_VERSION}")

# ---------- Instalação ----------
install(TARGETS iris RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES data/iris.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
install(FILES data/icons/iris.svg DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/scalable/apps)
foreach(size 48 64 128 256)
    if(EXISTS ${CMAKE_SOURCE_DIR}/data/icons/iris-${size}.png)
        install(FILES data/icons/iris-${size}.png
                DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/${size}x${size}/apps
                RENAME iris.png)
    endif()
endforeach()
