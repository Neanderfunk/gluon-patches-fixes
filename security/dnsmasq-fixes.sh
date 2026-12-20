#!/bin/bash
#
# dnsmasq 2.93: 36 Sicherheitsfixe aus openwrt-25.12 (Paketpatches 001-036,
# Stand ff0eef3370, 17.12.2026). openwrt-24.10 hat dnsmasq 2.93 ohne einen
# davon, nur 100 und 200.
#
# Auf dem Knoten laeuft dnsmasq-full als DNS-Cache fuer alle Clients
# (next_node, dns.cacheentries) und liest die Antworten der Upstream-Server.
# Darunter: CVE-2026-149676 (016, CVSS 9.2, Race im TCP-Pfad),
# CVE-2026-133730 (017/018), Heap-Schreibfehler (012, 013, 035), Lesefehler
# hinter Puffern (007, 021, 023, 026), die SAD-DNS-Abwehr (019, 024, 025,
# 036). Die DNSSEC-Fixe (020, 031, 033, 034) wirken bei uns nicht, wir bauen
# ohne DNSSEC (bugfixes/dnsmasq-no-dnssec.sh); ebenso die DHCP-, DHCPv6-,
# RA- und TFTP-Fixe, diese Teile laufen auf dem Knoten nicht. Sie kommen
# trotzdem mit, damit der Satz dem von 25.12 gleicht.
#
# 100 und 200 kommen in der Fassung von 25.12 (nur Zeilennummern
# aufgefrischt). PKG_RELEASE geht von 1 auf 101, damit das Paket sich von
# dem ungepatchten unterscheidet.
#
# Geprueft am 20.12.2026: alle 38 Patches mit patch -F0 auf dnsmasq-2.93.tar.xz
# (PKG_HASH aus openwrt-24.10), Host-Build ohne UBus und ohne DNSSEC
# fehlerfrei. Nicht auf einem Geraet getestet.
#
# Faellt weg, sobald openwrt-24.10 die Fixe selbst mitbringt oder dnsmasq
# 2.94 kommt. Das Skript bricht dann ab (anderer PKG_RELEASE, andere
# Version oder eigene Patches 0xx im Baum).
#
# Phase post-update. Wird aus dem Gluon-Verzeichnis heraus aufgerufen.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

SRC="$PATCH_DIR/openwrt"
PKG=package/network/services/dnsmasq
UNSER=101

# sha256 von 100 und 200 in openwrt-24.10 (34fa4b1a bis 7591ac62)
declare -A ALT=(
  [100-remove-old-runtime-kernel-support.patch]=abaf5832b92619d141d58a5a81ae785ba48f3f38f3bd41e2fdd4f42b66826a45
  [200-ubus_dns.patch]=c1aaa1b2bec2d2519f40f3754a2c53be6fc1c213a17cd6a566116a3f109d7ed2
)

echo "dnsmasq: 36 Sicherheitsfixe aus openwrt-25.12 (001-036)"

enter_dir openwrt

mk="$PKG/Makefile"
[ -f "$mk" ] || patch_abort "$mk gibt es nicht - passt der Pfad noch zum Baum?"
grep -q '^PKG_UPSTREAM_VERSION:=2.93$' "$mk" \
  || patch_abort "dnsmasq ist nicht mehr 2.93 - pruefen, ob die Fixe enthalten sind."

if grep -q "^PKG_RELEASE:=$UNSER\$" "$mk"; then
  echo "  $mk: PKG_RELEASE ist bereits $UNSER."
elif grep -q '^PKG_RELEASE:=1$' "$mk"; then
  sed -i "s/^PKG_RELEASE:=1\$/PKG_RELEASE:=$UNSER/" "$mk" \
    || patch_abort "$mk: PKG_RELEASE liess sich nicht setzen."
  echo "  $mk: PKG_RELEASE 1 -> $UNSER."
else
  patch_abort "$mk: PKG_RELEASE ist weder 1 noch $UNSER - hat openwrt-24.10 dnsmasq angefasst?"
fi

while read -r rel; do
  name="$(basename "$rel")"
  if [ -f "$rel" ] && cmp -s "$SRC/$rel" "$rel"; then
    echo "  $rel: liegt bereits im Baum."
    continue
  fi
  if [ -e "$rel" ]; then
    alt="${ALT[$name]:-}"
    [ -n "$alt" ] && [ "$(sha256sum <"$rel" | cut -d' ' -f1)" = "$alt" ] \
      || patch_abort "$rel existiert mit unbekanntem Inhalt - hat openwrt-24.10 dnsmasq angefasst?"
  fi
  cp "$SRC/$rel" "$rel" || patch_abort "$rel liess sich nicht kopieren."
  echo "  $rel: kopiert."
done < <(cd "$SRC" && find . -type f -path "*/$PKG/patches/*" -name '*.patch' | sed 's|^\./||' | sort)

# Keine fremden Patches neben unseren: sonst hat 24.10 nachgezogen.
fremd="$(cd "$PKG/patches" && for f in *.patch; do [ -f "$SRC/$PKG/patches/$f" ] || echo "$f"; done)"
[ -z "$fremd" ] || patch_abort "$PKG/patches enthaelt Patches, die nicht von uns sind: $fremd"
