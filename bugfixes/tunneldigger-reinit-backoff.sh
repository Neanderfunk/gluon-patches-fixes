#!/bin/bash
#
# tunneldigger-Client: Reinit mit wirksamer Pause, kein ioctl auf ein
# fehlendes mesh-vpn.
#
# Knoten mit Mesh-VPN an, aber ohne WAN (Mesh nur ueber LAN/WLAN): der Client
# dreht ohne Pause Reinit -> DNS scheitert -> Reinit, und jeder Reinit fragt
# per ioctl nach mesh-vpn. Der Kernel startet dafuer zweimal modprobe
# (netdev-mesh-vpn, mesh-vpn). Am WDR3600 115 modprobe in 30 s, Load 1,5,
# CPU 0 % idle; am Archer C25 jedes Mal vom Flash. Einzelheiten im Kopf von
# 100-tunneldigger-reinit-backoff-no-modprobe.patch.
#
# Nicht aktiv (28.12.2026): 101-tunneldigger-wait-for-ipv4.patch, ohne
# IPv4-Adresse am WAN sucht der Client gar keinen Broker. Gehoert zu
# mesh-vpn-dns-ipv6.sh, danach loest ohne WAN kein Brokername mehr auf. Beide
# nur zusammen einschalten, der Aufruf fuer 101 steht auskommentiert am Ende.
#
# Das Paket kommt aus dem Modul packages (freifunk-gluon/packages) und hat
# selbst kein patches/-Verzeichnis. Die Quellpatch-Datei muss also als neue
# Datei net/tunneldigger/patches/<name> ins Modul. Das geht nur ueber Gluons
# Modulpatches: dieses Skript baut daraus einen Patch fuer "git am" und legt
# ihn unter patches/packages/packages/ im Gluon-Baum ab, "make update" spielt
# ihn ein (scripts/patch.sh). Deshalb Phase pre-update. Direkt ins Modul
# kopiert wuerde die Datei beim naechsten Lauf von "git clean" entfernt.
#
# Die Quellpatch-Dateien gibt es nur einmal, hier in bugfixes/; die Modulpatches
# werden bei jedem Lauf daraus erzeugt. Zieht der Feed tunneldigger auf einen
# anderen Stand, scheitert der Paketbau laut am Patch - dann hier anpassen.
#
# Wird aus dem Gluon-Verzeichnis heraus aufgerufen, so wie apply.sh es tut.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

MODULE_DIR="patches/packages/packages"

# modulpatch <Quellpatch> <Zielname> <Datum> <Betreff>
# Das Datum steht fest, damit der erzeugte Patch von Lauf zu Lauf gleich
# bleibt (Vergleich unten, golden-Fingerabdruck).
modulpatch() {
  local SRC_PATCH="$1" TARGET="$MODULE_DIR/$2" DATUM="$3" BETREFF="$4"
  local PKG_FILE="net/tunneldigger/patches/$SRC_PATCH" LINES TMP

  [ -f "$PATCH_DIR/$SRC_PATCH" ] || patch_abort "$SRC_PATCH fehlt in bugfixes/."
  LINES="$(wc -l < "$PATCH_DIR/$SRC_PATCH")"
  TMP="$(mktemp)"
  {
    echo "From: Freifunk im Neanderland <projekt@neanderfunk.de>"
    echo "Date: $DATUM"
    echo "Subject: tunneldigger: $BETREFF"
    echo
    echo "Fuegt $PKG_FILE hinzu; die Begruendung steht im Kopf dieses Patches."
    echo
    echo "diff --git a/$PKG_FILE b/$PKG_FILE"
    echo "new file mode 100644"
    echo "--- /dev/null"
    echo "+++ b/$PKG_FILE"
    echo "@@ -0,0 +1,$LINES @@"
    sed 's/^/+/' "$PATCH_DIR/$SRC_PATCH"
  } > "$TMP"

  # Eine vorhandene, aber veraltete Kopie (unversioniert, ueberlebt git reset)
  # wird ersetzt.
  if [ -f "$TARGET" ] && cmp -s "$TMP" "$TARGET"; then
    echo "  $TARGET: liegt bereits im Baum."
    rm -f "$TMP"
  else
    mv "$TMP" "$TARGET" || patch_abort "$TARGET liess sich nicht anlegen."
    chmod 644 "$TARGET"
    echo "  $TARGET: angelegt."
  fi
}

echo "tunneldigger: Reinit mit Pause, kein modprobe fuer mesh-vpn (Modulpatch)"

# Gluon 2025.1 patcht den packages-Feed selbst nicht mehr, das Verzeichnis fehlt
# dort. scripts/patch.sh nimmt es trotzdem auf, sobald es existiert.
mkdir -p "$MODULE_DIR" || patch_abort "$MODULE_DIR liess sich nicht anlegen."

modulpatch 100-tunneldigger-reinit-backoff-no-modprobe.patch \
  0100-tunneldigger-reinit-backoff-no-modprobe.patch \
  "Sat, 12 Sep 2026 21:30:00 +0200" \
  "Reinit-Backoff, der wartet, kein modprobe fuer ein fehlendes mesh-vpn"
# Nicht aktiv, siehe oben:
# modulpatch 101-tunneldigger-wait-for-ipv4.patch \
#   0101-tunneldigger-wait-for-ipv4.patch \
#   "Mon, 28 Dec 2026 17:30:00 +0100" \
#   "ohne IPv4-Adresse am WAN keinen Broker suchen"
