#!/bin/bash
#
# dropbear 2020.81 (aus OpenWrt 21.02) statt 2019.78, mit ed25519, ohne ECDSA.
#
# Warum: dropbear 2019.78 kann als Hostkey und fuer die Anmeldung nur RSA mit
# SHA-1-Signaturen (ssh-rsa), das neuere OpenSSH-Clients nur noch auf
# ausdruecklichen Wunsch anbieten. Ausserdem liest 2019.78 je Algorithmenliste
# des Clients nur die ersten 20 Eintraege (MAX_PROPOSED_ALGO); OpenSSH 10.6
# bietet 20 Hostkey-Verfahren an, ein angehaengtes ssh-rsa steht an Stelle 21
# und der Schluesseltausch scheitert. 2020.81 kann ed25519 und liest bis zu 50
# Eintraege. CVE-2020-36254 (scp) ist darin behoben.
#
# Was das Skript tut:
#   - openwrt/package/network/services/dropbear: Makefile, Config.in und
#     patches/ aus dropbear-2020.81/ (Herkunft im Kopf der Dateien). files/
#     (Init, Config) bleiben aus 19.07: das Init aus 21.02 braucht
#     extra_command aus dem neueren rc.common. Im 19.07-Init kommt ed25519 in
#     die Liste der Hostkey-Typen, die beim Start erzeugt werden.
#   - patches/700-failsafe-mode.patch: Option -f, mit der gluon-setup-mode
#     dropbear startet (in 21.02 nicht mehr enthalten).
#   - targets/generic: DROPBEAR_ED25519 an (ar71xx-tiny ist SMALL_FLASH, dort
#     waere es sonst aus), CHACHA20POLY1305 aus. ECC bleibt aus (Vorgabe).
#
# Kosten: +5,0 KiB squashfs am WR841N v9 (alle 61 ar71xx-tiny-Images gleich),
# kein Image verliert einen 64-KiB-Block. Geprueft am WR841N v9: RSA-Hostkey
# bleibt, ed25519-Hostkey kommt beim ersten Start dazu, Anmeldung mit RSA und
# ed25519, dropbear -f laesst root ohne Passwort zu, ohne -f nicht.
#
# Phase post-update: make update setzt openwrt/ zurueck. Aufruf aus dem
# Gluon-Verzeichnis, so wie apply.sh es tut.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

SRC="$PATCH_DIR/dropbear-2020.81"
D=openwrt/package/network/services/dropbear

echo "dropbear 2020.81 mit ed25519, ohne ECDSA"

[ -f "$D/Makefile" ] || patch_abort "$D/Makefile fehlt - passt der Pfad noch zum Baum?"

if grep -q '^PKG_VERSION:=2020.81$' "$D/Makefile"; then
  echo "  $D: schon 2020.81."
else
  grep -q '^PKG_VERSION:=2019.78$' "$D/Makefile" \
    || patch_abort "$D ist weder 2019.78 noch 2020.81: $(grep '^PKG_VERSION' "$D/Makefile")"
  rm -rf "$D/patches" "$D/Makefile" "$D/Config.in"
  cp "$SRC/Makefile" "$SRC/Config.in" "$D/" || patch_abort "Makefile/Config.in liessen sich nicht kopieren."
  cp -r "$SRC/patches" "$D/patches" || patch_abort "patches/ liess sich nicht kopieren."
  echo "  $D: auf 2020.81 umgestellt."
fi

INIT="$D/files/dropbear.init"
if grep -q 'for ktype in ed25519 ecdsa rsa; do' "$INIT"; then
  echo "  $INIT: erzeugt schon ed25519."
else
  grep -q 'for ktype in ecdsa rsa; do' "$INIT" || patch_abort "$INIT: Hostkey-Schleife nicht gefunden."
  sed -i 's/for ktype in ecdsa rsa; do/for ktype in ed25519 ecdsa rsa; do/' "$INIT"
  echo "  $INIT: ed25519 in die Hostkey-Liste."
fi

if grep -q "^config('DROPBEAR_ED25519', true)$" targets/generic; then
  echo "  targets/generic: ed25519 schon an."
else
  printf '%s\n' "config('DROPBEAR_ED25519', true)" "config('DROPBEAR_CHACHA20POLY1305', false)" >> targets/generic
  echo "  targets/generic: ed25519 an, chacha20 aus."
fi
