#!/bin/bash
#
# Kernel: IPv6-Fragmente taeuschen conntrack (CVE-2026-139281), Backport von
# Linux 48d522b65fb0 "netfilter: nf_conntrack: avoid truncating IPv6 nexthdr
# offset" (7.4-rc1).
#
# find_prev_fhdr() in nf_conntrack_reasm.c (nf_defrag_ipv6) merkt sich den
# Offset des Next-Header-Felds in einem u8. Eine lange Kette von
# Erweiterungs-Headern laesst ihn ueber 255 laufen; conntrack verbucht dann ein
# anderes Tupel als die Zustellung. Damit lassen sich zustandsbehaftete
# Regeln (ct state established,related accept) ohne Anmeldung umgehen. Auf
# den Knoten betrifft das nur Pakete an den Knoten selbst (Client-Verkehr wird
# gebrueckt), dahinter liegt wenig; der Fix ist ein Einzeiler.
#
# Stand: 6.6.159 (OpenWrt 24.10 34fa4b1a, Gluon ac283dfb), alle Targets, keine
# OpenWrt-Patches an der Datei. Der Patch ist upstream unveraendert, nur die
# Zeilennummer angepasst; passt mit patch -F0 und git apply.
# Der Fix steckt ab Linux 6.6.163 im Stable-Zweig. Bringt OpenWrt 24.10
# einen Kernel ab 6.6.163 mit, bricht das Skript ab: dann Skript und Patch
# streichen.
#
# Phase post-update. Wird aus dem Gluon-Verzeichnis heraus aufgerufen.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

REL=target/linux/generic/backport-6.6/690-v7.4-netfilter-nf_conntrack-avoid-truncating-IPv6-nexthdr-offset.patch
SRC="$PATCH_DIR/openwrt/$REL"
DST="openwrt/$REL"

echo "Kernel: IPv6-conntrack Next-Header-Offset (CVE-2026-139281)"

[ -d "$(dirname "$DST")" ] || patch_abort "$(dirname "$DST") fehlt - passt der Pfad noch zum Baum?"

SUB=$(sed -n 's/^LINUX_VERSION-6\.6 = \.\([0-9]*\)$/\1/p' openwrt/include/kernel-6.6)
[ -n "$SUB" ] || patch_abort "openwrt/include/kernel-6.6: LINUX_VERSION-6.6 nicht gefunden."
if [ "$SUB" -ge 163 ]; then
  patch_abort "OpenWrt bringt Linux 6.6.$SUB mit, der Fix ist ab 6.6.163 drin. security/kernel-ipv6-conntrack-nhoff.sh und den Patch streichen."
fi

if [ -f "$DST" ] && cmp -s "$SRC" "$DST"; then
  echo "  $DST: liegt bereits im Baum."
else
  cp "$SRC" "$DST" || patch_abort "$DST liess sich nicht kopieren."
  echo "  $DST: kopiert."
fi
