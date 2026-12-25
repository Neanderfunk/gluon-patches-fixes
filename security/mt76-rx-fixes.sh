#!/bin/bash
#
# mt76: zehn Fixe, die in openwrt-25.12 (mt76 39c960c3) fehlen. Keine CVE.
#
# RX-Fixe (950-952 Felix Fietkau 29.11.2026, 953 Maoyi Xie 30.11.2026, 954
# Jiale Yao 25.09.2026):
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
# Treiber. In OpenWrt main seit mt76 8ff5a5a1 (17.12.2026, alle fuenf).
#
# Nachtrag 20.12.2026 (Upstream-Durchsicht, mt76 pending):
#   955 0cee182b  mt7915: erstes Fragment nur mit Station dahinter. Sonst
#                 nimmt der Treiber die globale wcid 0 als Station und fuellt
#                 den 802.11-Kopf aus fremden Feldern. Ergaenzt 950.
#   956 124a0822  mt7915: Station erst freigeben, wenn der Poller sie nicht
#                 mehr benutzt (Use-after-free, mit KASAN nachgestellt).
#   957 7474835f  mt7615 (MT7663): fuer Gruppenrahmen keinen Host-TX-Status
#                 anfordern. Sonst bleibt der Gruppenverkehr (ARP, ND, RA)
#                 stehen, wenn die letzte Station im Stromsparmodus geht.
#                 Betrifft bei uns u.a. Archer C50 v6, WR902AC v4, Xiaomi 4A
#                 100M intl v2, Wavlink WS-WN572HP3-4G, Cudy AP1300 Outdoor.
#   958 db325d8a  mt76x02: ersten verschluesselten Rahmen nicht mit PN 0
#                 senden (der Empfaenger verwirft ihn als Replay). Wirkt nur
#                 bei verschluesseltem WLAN, etwa dem privaten WLAN.
# In OpenWrt main seit mt76 a09ffc45 (957) und 610d5b98 (955, 956, 958).
#
# Nachtrag 21.12.2026:
#   959 6a2f1454  A-MSDU-Teile verwerfen, wenn die Station inzwischen
#                 abgemeldet ist (Use-after-free im gemeinsamen RX-Pfad).
#                 Wirkt fuer mt7915 (MT7915, MT7981, MT7986) und mt7615
#                 (MT7615, MT7613, MT7663, MT7629), in allen WLANs.
#                 Rueckportierung: nur der Kontext angepasst, die
#                 geaenderten Zeilen sind dieselben wie im Original.
#                 In OpenWrt main (mt76 8ff5a5a1), nicht in 24.10/25.12.
#
# Geprueft am 25.12.2026 auf mt76 39c960c3 hinter allen 100 Paketpatches von
# OpenWrt 28b2ec11 und Gluon v2026.1, mit patch -F0: 950-958 unveraendert,
# 959 mit neuem Kontext (geaenderte Zeilen wie im Original). Keiner der zehn
# ist dort schon enthalten. Gebaut 26.12.2026.
# Bricht ab, sobald openwrt-25.12 mt76 anhebt: dann pruefen, welche Fixe
# enthalten sind, und das Skript anpassen oder streichen.
#
# Phase post-update. Wird aus dem Gluon-Verzeichnis heraus aufgerufen.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

SRC="$PATCH_DIR/openwrt"
MT76_PIN=39c960c3ada558b4c2e7915772483d3731573d09

echo "mt76: Fixe 950-959 (RX-Pruefungen, mt7915-Station, MT7663-Gruppenrahmen, mt76x02-PN, RX-A-MSDU)"

enter_dir openwrt

mk=package/kernel/mt76/Makefile
[ -f "$mk" ] || patch_abort "$mk gibt es nicht - passt der Pfad noch zum Baum?"
grep -q "^PKG_SOURCE_VERSION:=$MT76_PIN\$" "$mk" \
  || patch_abort "mt76 ist nicht mehr auf $MT76_PIN - Fixe 950-959 dort pruefen."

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
