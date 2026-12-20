#!/bin/bash
#
# Legt den Paketpatch ab, den Gluon auf das Modul packages/gluon anwendet:
#   0102  simple-tc: Burst des Ingress-Policers mit der Rate skalieren
#         (gluon-packages 66d6daaf, Florian Maurer, in Gluon main seit
#         15.12.2026 und damit in v2026.1, nicht in v2025.1.x)
#
# Mit eingeschalteter Bandbreitenbegrenzung des Mesh-VPN liess der Policer
# nur einen festen Burst von 10 KiB zu, rund 8 volle Pakete. Pakete kommen
# oft gebuendelt, der Policer verwarf einen Teil jedes Buendels, und TCP
# blieb weit unter der eingestellten Rate haengen (laut Commit 4.7 statt 20
# und 5.2 statt 80 Mbit/s). Seit Jahren bekannt. Mit Fix: Burst fuer 50 ms
# der Rate, mindestens 10 KiB (18.1 bzw. 70.1 Mbit/s).
#
# Wirkt nur auf Knoten, auf denen die Begrenzung eingeschaltet ist; in der
# Site ist sie aus (mesh_vpn.bandwidth_limit.enabled = false).
#
# Geprueft am 20.12.2026: "git am" auf gluon-packages 5542558 hinter 0100 und
# 0101, simple-tc.c mit dem OpenWrt-Compiler (gcc 14.3, -Wall -Wextra) ohne
# Warnung. Nicht auf einem Geraet getestet.
#
# Faellt weg, sobald v2025.1.x gluon-packages auf 66d6daaf oder spaeter
# anhebt; dann scheitert "git am" laut.
#
# Wieder abschalten: in apply.sh auskommentieren UND im Gluon-Baum
# patches/packages/gluon/0102-simple-tc-scale-the-ingress-policer-burst-with-the-rate.patch
# loeschen. Die Kopie ist unversioniert, ueberlebt "git reset" und wuerde
# sonst weiter eingespielt.
#
# Laeuft in der Phase pre-update: die Datei landet unter patches/packages/gluon
# im Gluon-Baum, und "make update" spielt sie ueber scripts/patch.sh per
# "git am" auf das Modul ein.
#
# Wird aus dem Gluon-Verzeichnis heraus aufgerufen, so wie apply.sh es tut.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

echo "Gluon-Paketpatch fuer make update bereitlegen (simple-tc Ingress-Burst)"

TC_SRC="$PATCH_DIR/gluon-packages-simple-tc-ingress-burst.patch"
TC_DST="patches/packages/gluon/0102-simple-tc-scale-the-ingress-policer-burst-with-the-rate.patch"
[ -f "$TC_SRC" ] || patch_abort "$TC_SRC fehlt."
mkdir -p "$(dirname "$TC_DST")" || patch_abort "$(dirname "$TC_DST") liess sich nicht anlegen."
if [ -f "$TC_DST" ] && cmp -s "$TC_SRC" "$TC_DST"; then
  echo "  $TC_DST: liegt bereits im Baum."
else
  cp "$TC_SRC" "$TC_DST" || patch_abort "$TC_DST liess sich nicht anlegen."
  echo "  $TC_DST: kopiert."
fi
