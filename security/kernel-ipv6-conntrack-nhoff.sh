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
# Stand: 4.14.275 (OpenWrt 19.07 1da2e82c, Gluon 3181e496), alle Targets, keine
# OpenWrt-Patches an der Datei. Der Patch ist upstream unveraendert, nur die
# Zeilennummer angepasst; passt mit patch -F0 und git apply.
# Linux 4.14 ist seit Januar 2024 ohne Stable-Pflege, einen Fix gibt es dort
# nur ueber diesen Patch.
#
# Phase post-update. Wird aus dem Gluon-Verzeichnis heraus aufgerufen.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

REL=target/linux/generic/backport-4.14/690-v7.4-netfilter-nf_conntrack-avoid-truncating-IPv6-nexthdr-offset.patch
SRC="$PATCH_DIR/openwrt/$REL"
DST="openwrt/$REL"

echo "Kernel: IPv6-conntrack Next-Header-Offset (CVE-2026-139281)"

[ -d "$(dirname "$DST")" ] || patch_abort "$(dirname "$DST") fehlt - passt der Pfad noch zum Baum?"

if [ -f "$DST" ] && cmp -s "$SRC" "$DST"; then
  echo "  $DST: liegt bereits im Baum."
else
  cp "$SRC" "$DST" || patch_abort "$DST liess sich nicht kopieren."
  echo "  $DST: kopiert."
fi
