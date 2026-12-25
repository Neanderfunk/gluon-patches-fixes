#!/bin/bash
#
# Prueft nur, patcht nichts: Bringt der OpenWrt-Stand die Sicherheitsfixe mit,
# die dieses Repo im Branch v2025.1.x noch selbst einspielt? Gluon v2026.1
# (OpenWrt 9cb3f1e6) hat den dnsmasq-Patchsatz 028-036 noch nicht, OpenWrt
# v25.12.7 (28b2ec11) hat ihn. Ein Bau auf einem aelteren Stand soll abbrechen,
# statt still ohne die Fixe durchzulaufen.
#
#   dnsmasq 2.93  Patches bis 036 (ff0eef3370) oder eine neuere Version
#   uhttpd        Header-Grenze f6c2fcfa (GHSA-vhx4-3p5q-m59q), ab Quellstand
#                 2026-11-05
#   Kernel        IPv6-conntrack (CVE-2026-139281), ab 6.12.119
#
# Phase post-update. Wird aus dem Gluon-Verzeichnis heraus aufgerufen.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

echo "OpenWrt-Stand: Sicherheitsfixe von dnsmasq, uhttpd und Kernel enthalten?"

enter_dir openwrt

# wert <makefile> <variable>
wert () { sed -n "s/^$2 *:= *//p" "$1" | head -n1; }

DM=package/network/services/dnsmasq
UH=package/network/services/uhttpd
KV=target/linux/generic/kernel-6.12
for f in "$DM/Makefile" "$UH/Makefile" "$KV"; do
  [ -f "$f" ] || patch_abort "$f gibt es nicht - passt der Pfad noch zum Baum?"
done

v="$(wert "$DM/Makefile" PKG_UPSTREAM_VERSION)"
if [ "$v" = 2.93 ]; then
  compgen -G "$DM/patches/036-*.patch" >/dev/null \
    || patch_abort "dnsmasq 2.93 ohne die Patches bis 036 - OpenWrt mindestens auf ff0eef3370 heben."
elif [ "$(printf '%s\n' 2.93 "$v" | sort -V | tail -n1)" != "$v" ]; then
  patch_abort "dnsmasq '$v' ist aelter als 2.93."
fi
echo "  dnsmasq $v: ok"

d="$(wert "$UH/Makefile" PKG_SOURCE_DATE)"
[[ "$d" > "2026-11-04" ]] || patch_abort "uhttpd vom '$d' ohne Header-Grenze (f6c2fcfa)."
echo "  uhttpd $d: ok"

k="$(sed -n 's/^LINUX_VERSION-6\.12 *= *\.//p' "$KV")"
[ "${k:-0}" -ge 119 ] || patch_abort "Kernel 6.12.$k ohne den conntrack-Fix (ab 6.12.119)."
echo "  Kernel 6.12.$k: ok"
