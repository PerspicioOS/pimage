#!/bin/sh
# Gera o pacote .deb do Iris (rodar dentro da pasta do projeto, no Debian 13).
set -e
cd "$(dirname "$0")"

# Evita erro de "relógio" quando o zip veio de outro computador
find . -type f -exec touch {} +

sudo apt install -y build-essential debhelper dpkg-dev fakeroot cmake ninja-build pkg-config \
    qt6-base-dev qt6-declarative-dev qt6-declarative-dev-tools libkf6windowsystem-dev

dpkg-buildpackage -us -uc -b

VERSION=$(dpkg-parsechangelog -S Version)
ARCH=$(dpkg --print-architecture)
echo
echo "Pronto! O pacote está na pasta acima:"
ls -1 "../iris_${VERSION}_${ARCH}.deb"
echo "Instalar:  sudo apt install ../iris_${VERSION}_${ARCH}.deb"
