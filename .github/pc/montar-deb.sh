#!/usr/bin/env bash
# Monta o .deb do Longboard Serra a partir do binário exportado. Uso: montar-deb.sh <versão>
set -euo pipefail
V="$1"
R=build/deb
rm -rf "$R"
mkdir -p "$R/DEBIAN" "$R/opt/longboard-serra" "$R/usr/bin" "$R/usr/share/applications" "$R/usr/share/icons/hicolor/512x512/apps"
cp build/linux/LongboardSerra.x86_64 "$R/opt/longboard-serra/LongboardSerra.x86_64"
chmod 755 "$R/opt/longboard-serra/LongboardSerra.x86_64"
ln -s /opt/longboard-serra/LongboardSerra.x86_64 "$R/usr/bin/longboard-serra"
cp assets/icone_512.png "$R/usr/share/icons/hicolor/512x512/apps/longboard-serra.png"
cat > "$R/usr/share/applications/longboard-serra.desktop" <<D
[Desktop Entry]
Type=Application
Name=Longboard Serra
Comment=Downhill de longboard nas serras brasileiras
Exec=/opt/longboard-serra/LongboardSerra.x86_64
Icon=longboard-serra
Categories=Game;SportsGame;
Terminal=false
D
cat > "$R/DEBIAN/control" <<C
Package: longboard-serra
Version: $V
Section: games
Priority: optional
Architecture: amd64
Maintainer: Vetorial Tech <sem-email@vetorial.invalid>
Depends: libc6, libgl1
Description: Longboard Serra
 Downhill de longboard nas serras brasileiras, da Vetorial Tech.
C
dpkg-deb --root-owner-group --build "$R" build/longboard-serra.deb
