# PImage — visualizador de imagens do Perspicio OS  (v0.1.4)

C++ / Qt 6 (QML). Requer Qt >= 6.7 (o Debian 13 traz 6.8).
A aparência vem do **Perspicio UI** (`import Perspicio.UI`, pacote `qml6-module-perspicio-ui`):
tema, janela Liquid Glass com desfoque, barra de título, botões, menu, janelinhas, estado vazio
e aviso. O PImage guarda só o que é de visualizador de imagens.

Licença: **MIT** (arquivo `LICENSE`). Copyright (c) 2026 Perspicio OS. Use, altere, redistribua
e venda à vontade, inclusive em projetos com outra licença; só mantenha o aviso de créditos.
Repositório: https://github.com/PerspicioOS/pimage

## Gerar o pacote .deb (Debian 13)
Antes, o Perspicio UI precisa estar instalado (na pasta do `perspicio-ui`):

    ./build-deb.sh && sudo apt install ../qml6-module-perspicio-ui_0.1.0_amd64.deb

Depois, na pasta do PImage:

    ./build-deb.sh
    sudo apt install ../pimage_0.1.4_amd64.deb

O script instala o necessário para compilar, gera o pacote na pasta acima e
corrige datas de arquivos (evita erro de relógio ao descompactar o zip).
Instale sempre o arquivo com a versão no nome; `../pimage_*.deb` pode pegar pacotes antigos.

Instalar o PImage **não** remove o Gwenview nem muda qual programa abre as imagens.

## Vindo do Iris

O PImage é o antigo Iris, com outro nome. Instale o pacote novo por cima, sem desinstalar o antigo: ele substitui o `iris` sozinho. Feche o
Iris antes, para que as últimas alterações dele entrem na cópia.

    sudo apt install ../pimage_0.1.4_amd64.deb

O Iris não guardava configurações nem histórico; não há outros dados a migrar.

As associações de arquivos (`mimeapps.list`) passam de `iris.desktop` para `pimage.desktop`. O pacote
mantém um `iris.desktop` oculto e o comando `iris` como ponte: imagens, documentos e atalhos fixados
que ainda usem o nome antigo abrem o PImage.

## Compilar sem empacotar (para testar)
    sudo apt install build-essential cmake ninja-build qt6-base-dev qt6-declarative-dev \
        qt6-declarative-dev-tools qml6-module-qtquick qml6-module-qtquick-controls \
        qml6-module-qtquick-dialogs qml6-module-qt-labs-folderlistmodel \
        qml6-module-qtquick-layouts qml6-module-qtquick-window qml6-module-qtquick-templates \
        qml6-module-qtqml-workerscript qt6-image-formats-plugins qt6-svg-plugins
    # + o pacote qml6-module-perspicio-ui instalado (veja acima)
    cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
    cmake --build build
    ./build/pimage                 # ou: ./build/pimage foto.jpg   /   ./build/pimage /pasta/de/fotos

## Dependências
Para compilar: cmake (>= 3.21), ninja-build, qt6-base-dev, qt6-declarative-dev,
qt6-declarative-dev-tools (todos >= 6.7) e `qml6-module-perspicio-ui` (>= 0.1.0).

Para rodar (o pacote já puxa tudo): `qml6-module-perspicio-ui` (>= 0.1.0 e < 0.2), módulos
QML do Qt Quick (controls, dialogs, layouts, window, templates, workerscript,
labs-folderlistmodel), `qt6-image-formats-plugins` (WebP e TIFF), `qt6-svg-plugins` (SVG).
Recomendado: `xdg-utils` (para "Definir como padrão").
O desfoque do fundo é feito pelo Perspicio UI; o PImage não depende mais do KF6WindowSystem.
A Perspicio UI Gallery **não** é necessária.

O PImage não depende do Fine, nem o Fine do PImage: os dois só compartilham o Perspicio UI.
Nenhuma biblioteca extra para EXIF: a leitura é feita pelo próprio PImage.

## Tornar o PImage o visualizador padrão
Pelo próprio PImage: menu `⋯` → **Definir como padrão** (pergunta antes; vale só para o seu usuário).

Pelo terminal (um usuário):
    xdg-mime default pimage.desktop image/jpeg image/png image/webp image/bmp image/x-bmp \
        image/gif image/tiff image/svg+xml image/svg+xml-compressed

Na ISO (todos os usuários novos), em /etc/skel/.config/mimeapps.list:
    [Default Applications]
    image/jpeg=pimage.desktop;
    image/png=pimage.desktop;
    image/webp=pimage.desktop;
    image/bmp=pimage.desktop;
    image/gif=pimage.desktop;
    image/tiff=pimage.desktop;
    image/svg+xml=pimage.desktop;

## Integração com o Fine
- No Fine, o PImage aparece em "Abrir com" para todas as imagens (pelo `pimage.desktop`).
  Depois de "Definir como padrão", o clique duplo numa imagem no Fine abre o PImage.
- No PImage, "Abrir pasta" (painel de informações ou menu `⋯`) abre a pasta no gerenciador de
  arquivos padrão. No Perspicio, com o Fine como padrão, é o Fine que abre.
- Arrastar imagens do Fine para a janela do PImage abre a imagem.

## Funcionalidades (as mesmas desde a 0.1.0)
**Abrir:** pelo gerenciador de arquivos, `Ctrl+O`, arrastar e soltar (arquivo ou pasta), linha de
comando (caminho ou `file://`). Formatos: JPEG, PNG, WebP, BMP, GIF (animado), TIFF e SVG.
Imagens sem extensão também abrem, reconhecidas pelo conteúdo.

**Ver:** ajustar à janela (não amplia fotos pequenas além de 100%); tamanho original;
proporção preservada; orientação EXIF respeitada; transparência preservada (aparece o vidro
da janela atrás); GIF animado; SVG redesenhado no tamanho em que aparece (sempre nítido).

**Navegar:** setas do teclado e botões redondos nas laterais (somem com o mouse parado);
ordem natural (`foto2` antes de `foto10`); posição "3 de 27" na barra; `Home`/`End` para a
primeira/última. A lista acompanha a pasta: fotos novas entram e apagadas saem sozinhas.

**Zoom e rotação (sem alterar o arquivo):** roda do mouse (no ponto do cursor), pinça no
touchpad, `+`/`-`, porcentagem clicável na barra, clique duplo alterna ajustar/100%;
arrastar para mover a imagem ampliada; girar 90° para os dois lados.

**Tela cheia e slides:** `F11`; fundo escuro; barra flutuante embaixo que some sozinha junto
com o cursor. `F5` inicia a apresentação (tela cheia, 4 s por imagem, volta ao começo no fim).

**Informações (`I`):** nome, formato, dimensões, tamanho, data de criação (se o sistema de
arquivos informar), data de modificação, data da foto, câmera, lente, abertura, exposição, ISO,
distância focal e pasta. Em painel flutuante, sem barra lateral fixa.

**Desempenho e segurança:** a foto abre no tamanho da tela (no máximo 4096 px no lado maior);
a resolução maior só é carregada ao ampliar, e é liberada ao voltar. A próxima foto da pasta
é pré-carregada, para a troca ser instantânea. Limite de 512 MB por imagem ao abrir. Arquivo
corrompido mostra um aviso e não trava o app. Sem internet, sem telemetria e sem anúncios, e o
app nunca pede senha de administrador.

## Atalhos
Ctrl+O abrir · Ctrl+W fechar janela · Ctrl+Q sair · → próxima · ← anterior · Home/End primeira/última
\+ ampliar · − reduzir · Ctrl+0 ajustar à janela · Ctrl+1 tamanho original
R girar à direita · Shift+R girar à esquerda · F11 tela cheia · Esc sair da tela cheia
I informações · F5 apresentação de slides
Tab percorre os botões da barra (Espaço ou Enter aciona), recurso do Perspicio UI

## Estrutura
    src/main.cpp          inicialização, linha de comando, limite de memória
    src/imagefolder.*     imagens da pasta, ordem natural, acompanha mudanças na pasta
    src/imageinfo.*       dimensões, formato, datas e informações para o painel
    src/exif.*            leitura do EXIF (JPEG, PNG, WebP, TIFF), com conferência de limites
    src/formats.*         extensões e tipos MIME suportados
    src/system.*          abrir pasta, definir como padrão
    src/legacymigration.* associações de arquivos do nome antigo (Iris)
    qml/Main.qml          janela (GlassWindow), barra (TitleBar), atalhos, tela cheia, slides,
                          arrastar e soltar, menu, avisos
    qml/ImageView.qml     área da imagem: ajustar, zoom, mover, girar, camadas de resolução
    qml/InfoPanel.qml     painel de informações (sobre um GlassPanel)
    qml/NavButton.qml     botões laterais anterior/próxima
    data/                 pimage.desktop, ícones (SVG + PNG 48/64/128/256) e a ponte iris.desktop
    debian/               empacotamento

Componentes que vêm do Perspicio UI: `Theme`, `GlassWindow`, `TitleBar`, `WindowControls`,
`ResizeHandles`, `WindowBlur`, `ToolbarButton`, `PillButton`, `GlassMenu`, `GlassMenuItem`,
`GlassMenuSeparator`, `ConfirmDialog`, `AboutDialog`, `EmptyState`, `Toast`, `GlassPanel`,
`Separator`. Ficam no PImage (específicos do visualizador): `ImageView`, `InfoPanel`,
`NavButton` e o indicador de zoom da barra.

## Publicar no GitHub
Repositório: https://github.com/PerspicioOS/pimage. Na pasta do projeto:

    git add -A
    git commit -m "PImage 0.1.3: restore release traceability"
    git tag v0.1.3
    git push && git push --tags
