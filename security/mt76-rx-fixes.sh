#!/bin/bash
#
# mt76: fuenf RX-Fixe (950-952 Felix Fietkau 29.11.2026, 953 Maoyi Xie
# 30.11.2026, 954 Jiale Yao 25.09.2026), die in openwrt-24.10 (mt76 eb567bc7)
# fehlen. Keine CVE.
#   950 025dd5b2  connac: erstes Fragment ohne vollstaendigen Ethernet-Kopf
#                 verwerfen. Der Pfad laeuft fuer Mesh Point (802.11s), weil
#                 die Hardware dort nicht nach 802.3 uebersetzt.
#   951 b44e6b26  mt7915 (auch MT7981/MT7986): Rahmen verwerfen, deren
#                 hdr_gap hinter den linearen Daten liegt. Sonst BUG() in
#                 __skb_pull() oder ein Schreiben vor skb->head.
#   952 5b73860d  mt7615 (auch MT7613/MT7663, MT7629): beides wie 950/951 in
#                 der eigenen Kopie des Treibers.
#   953 fb048281  mt7603 (MT7603, MT7628/MT7688): hdr_gap wie 951. Laut
#                 Commit per statischer Analyse gefunden, nicht auf Hardware
#                 getestet.
#   954 27a48eed  mt76x02 (MT7612, MT7610, MT7602): L2- und PN-Polsterung aus
#                 dem Deskriptor gegen die Rahmenlaenge pruefen.
# Anlass: Pruefung zu CVE-2026-79062 (MediaTek-Herstellertreiber mt_wifi,
# trifft mt76 nicht). Die Fixe sind aehnliche Haertungen im freien
# Treiber.
# Geprueft am 18.12.2026: unveraenderte Cherry-picks auf eb567bc7, hinter
# OpenWrts Paketpatches 100-900 mit patch -F0. In OpenWrt main seit mt76
# 8ff5a5a1 (17.12.2026, alle fuenf), in openwrt-25.12 noch nicht.
# Bricht ab, sobald openwrt-24.10 mt76 anhebt: dann pruefen, ob die Fixe
# enthalten sind, und das Skript gegebenenfalls streichen.
#
# Phase post-update. Wird aus dem Gluon-Verzeichnis heraus aufgerufen.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

SRC="$PATCH_DIR/openwrt"
MT76_PIN=eb567bc7f9b692bbf1ddfe31dd740861c58ec85b

echo "mt76: RX-Fixe 025dd5b2, b44e6b26, 5b73860d, fb048281, 27a48eed (950-954)"

enter_dir openwrt

mk=package/kernel/mt76/Makefile
[ -f "$mk" ] || patch_abort "$mk gibt es nicht - passt der Pfad noch zum Baum?"
grep -q "^PKG_SOURCE_VERSION:=$MT76_PIN\$" "$mk" \
  || patch_abort "mt76 ist nicht mehr auf $MT76_PIN - Fixe 950-954 dort pruefen."

while read -r rel; do
  dir="$(dirname "$rel")"
  [ -d "$dir" ] || patch_abort "$dir gibt es nicht - passt der Pfad noch zum Baum?"
  if [ -f "$rel" ] && cmp -s "$SRC/$rel" "$rel"; then
    echo "  $rel: liegt bereits im Baum."
  else
    [ -e "$rel" ] && patch_abort "$rel existiert mit anderem Inhalt - hat OpenWrt die Nummer belegt?"
    cp "$SRC/$rel" "$rel" || patch_abort "$rel liess sich nicht kopieren."
    echo "  $rel: kopiert."
  fi
done < <(cd "$SRC" && find . -type f -path '*/kernel/mt76/*' -name '*.patch' | sed 's|^\./||' | sort)
