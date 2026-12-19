# Iris — visualizador de imagens do Perspicio OS  (v0.1.0)

C++ / Qt 6 (QML). Requer Qt >= 6.7 (o Debian 13 traz 6.8).
Mesma identidade visual e mesma arquitetura do Fine 0.1.3: os componentes de tema,
botões, menus, janelinhas, bordas de redimensionar e o desfoque do fundo vêm do Fine.

Licença: GPL-3.0-or-later (arquivo `LICENSE`).
Repositório: https://github.com/PerspicioOS/iris

## Gerar o pacote .deb (Debian 13)
    ./build-deb.sh
    sudo apt install ../iris_0.1.0_amd64.deb

O script instala o necessário para compilar, gera o pacote na pasta acima e
corrige datas de arquivos (evita erro de relógio ao descompactar o zip).
Instale sempre o arquivo com a versão no nome; `../iris_*.deb` pode pegar pacotes antigos.

Instalar o Iris **não** remove o Gwenview nem muda qual programa abre as imagens.

## Compilar sem empacotar (para testar)
    sudo apt install build-essential cmake ninja-build qt6-base-dev qt6-declarative-dev \
        qt6-declarative-dev-tools qml6-module-qtquick qml6-module-qtquick-controls \
        qml6-module-qtquick-dialogs qml6-module-qt-labs-folderlistmodel \
        qml6-module-qtquick-layouts qml6-module-qtquick-window qml6-module-qtquick-templates \
        qml6-module-qtqml-workerscript qt6-image-formats-plugins qt6-svg-plugins \
        libkf6windowsystem-dev
    cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
    cmake --build build
    ./build/iris                 # ou: ./build/iris foto.jpg   /   ./build/iris /pasta/de/fotos

## Dependências
Para compilar: cmake (>= 3.21), ninja-build, qt6-base-dev, qt6-declarative-dev,
qt6-declarative-dev-tools (todos >= 6.7), libkf6windowsystem-dev (desfoque do fundo).

Para rodar (o pacote já puxa tudo): módulos QML do Qt Quick (controls, dialogs, layouts,
window, templates, workerscript, labs-folderlistmodel), `qt6-image-formats-plugins`
(WebP e TIFF), `qt6-svg-plugins` (SVG). Recomendado: `xdg-utils` (para "Definir como padrão").
Nenhuma biblioteca extra para EXIF: a leitura é feita pelo próprio Iris.

## Tornar o Iris o visualizador padrão
Pelo próprio Iris: menu `⋯` → **Definir como padrão** (pergunta antes; vale só para o seu usuário).

Pelo terminal (um usuário):
    xdg-mime default iris.desktop image/jpeg image/png image/webp image/bmp image/x-bmp \
        image/gif image/tiff image/svg+xml image/svg+xml-compressed

Na ISO (todos os usuários novos), em /etc/skel/.config/mimeapps.list:
    [Default Applications]
    image/jpeg=iris.desktop;
    image/png=iris.desktop;
    image/webp=iris.desktop;
    image/bmp=iris.desktop;
    image/gif=iris.desktop;
    image/tiff=iris.desktop;
    image/svg+xml=iris.desktop;

## Integração com o Fine
- No Fine, o Iris aparece em "Abrir com" para todas as imagens (pelo `iris.desktop`).
  Depois de "Definir como padrão", o clique duplo numa imagem no Fine abre o Iris.
- No Iris, "Abrir pasta" (painel de informações ou menu `⋯`) abre a pasta no gerenciador de
  arquivos padrão. No Perspicio, com o Fine como padrão, é o Fine que abre.
- Arrastar imagens do Fine para a janela do Iris abre a imagem.

## O que tem na 0.1.0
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

## Estrutura
    src/main.cpp          inicialização, linha de comando, limite de memória
    src/imagefolder.*     imagens da pasta, ordem natural, acompanha mudanças na pasta
    src/imageinfo.*       dimensões, formato, datas e informações para o painel
    src/exif.*            leitura do EXIF (JPEG, PNG, WebP, TIFF), com conferência de limites
    src/formats.*         extensões e tipos MIME suportados
    src/system.*          abrir pasta, definir como padrão
    src/windowblur.*      desfoque do fundo pelo KWin (do Fine)
    qml/Main.qml          janela, barra, atalhos, tela cheia, slides, arrastar e soltar
    qml/ImageView.qml     área da imagem: ajustar, zoom, mover, girar, camadas de resolução
    qml/InfoPanel.qml     painel de informações
    qml/EmptyState.qml    tela inicial e aviso de erro
    qml/NavButton.qml     botões laterais anterior/próxima
    qml/AboutDialog.qml   sobre o Iris
    qml/Theme.qml, ToolbarButton, PillButton, FineMenu*, ConfirmDialog, ResizeHandles
                          componentes do Fine (ConfirmDialog ganhou a opção `danger`)
    data/                 iris.desktop e ícones (SVG + PNG 48/64/128/256)
    debian/               empacotamento

## Publicar no GitHub
    git init
    git add -A
    git commit -m "Iris 0.1.0: primeira versão"
    git tag v0.1.0
    git branch -M main
    git remote add origin git@github.com:PerspicioOS/iris.git
    git push -u origin main && git push --tags
