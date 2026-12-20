#!/bin/bash
#
# Sicherheits-Backports fuer Userspace-Pakete der Sackgasse (Gluon 2021.1,
# OpenWrt 19.07). Recherche 04.10.2026.
#
#   uhttpd 100        Header-Anzahl und -Bytes je Request begrenzen (GHSA-vhx4-
#                     3p5q-m59q): Statusseite sonst per Speicher-DoS aus dem
#                     Client-Netz und Mesh
#   dnsmasq 0124-0126 EDNS-Default 1232 (CVE-2023-28450), 0125 kappt die
#                     weitergereichte Groesse; 0126 allein schneidet in 2.80
#                     grosse Antworten ohne TC-Bit ab, nur als Dreierreihe nehmen
#   dnsmasq 0127-0133 aus den 36 Fixen 001-036 (OpenWrt 25.12, Dez. 2026) die,
#                     deren Fehler es in 2.80 gibt (Durchsicht 20.12.2026):
#                     004 Hostname an dhcp-script, 011/029 DHCPv6-FQDN-Grenzen,
#                     018 send_ra_alias Use-after-free, 023 ECS-Option 1 Byte
#                     hinter dem Puffer, 028 dhcp-name-match "wpad.x", 035
#                     querystr 2 Byte Heap-Schreiben. 023/028 angepasst.
#                     Nicht uebernommen, weil 2.80 den Fehler nicht hat:
#                     001/013/015 (Blockdata-Kette fuer beliebige RRs gibt es
#                     erst ab 2.86; 2.80 schliesst die Pipe bei Fehlern), 002/003
#                     (Retry-Pfad mit Stash und 0x20-Kodierung), 008/021/026
#                     (2.80 cacht kein SOA, skip_name prueft gegen Paketende),
#                     016 (Kind schreibt im Alarm-Handler nicht in die Pipe),
#                     010 (kein TFTP-Prefetch), 005/006/009 (Laufzeit,
#                     DNSSEC). Alles in dnssec.c (007, 012, 020, 031-034):
#                     ohne DNSSEC gebaut. Nicht erreicht, weil auf dem Knoten
#                     aus: 014 TFTP, 017/027/030 DHCP-Relay, 022 DHCPv6-Tags.
#                     019/024/025/036 (SAD-DNS-Abwehr per connect()) sind ein
#                     Umbau der Upstream-Sockets, nicht portiert.
#   uclient 100/101   state-change-Timeout beim Trennen, Content-Length und
#                     Chunk-Groessen pruefen
#   odhcp6c 100       Advertise-IA Overread (WAN), von Hand angepasst
#   busybox 540       udhcpc DHCP_SUBNET-Laenge (CVE-2019-5747)
#   ubus 100-102      ubusd Pattern-Laengen und Event-ACL (CVE-2025-62526)
#   autoupdater 100/101  uclient: early returns, Segfault nach abgebrochenem
#                     HTTP-Request (Gluon-packages 5521926, e4bd7a4)
#   autoupdater 102   feindliche Manifest-Responses sofort abbrechen (ueberlange
#                     Zeile, ueber 1 MiB, mehr als 64 Signaturen; Response ohne
#                     "---" als "kein Manifest"), Port der 2025.1-Haertung, seit
#                     20.12.2026; dort am Testbed bestanden. Hier: patch -F0 auf
#                     9f4be8aa hinter 100/101, Syntaxpruefung gcc 14.3 -Wall
#   sse-multiplex 100 Pipe-FD-Leck der Statusseite (Gluon-packages 04d2b6f)
#
# Die Patchdateien liegen unter userspace-backports/ in derselben Pfadstruktur
# wie im Gluon-Baum (openwrt/... und packages/gluon/...) und werden in die
# patches/-Verzeichnisse der Pakete kopiert, die es ggf. erst anlegt. Jede Datei
# traegt Original-Commit und Backport-Vermerk im Kopf. Geprueft am 04.10.2026:
# patch --fuzz=0 in Bau-Reihenfolge gegen die echten Quellstaende, Paketbau
# mit gcc 7.5.0/musl.
#
# Phase post-update: make update setzt openwrt/ und packages/* zurueck.
# Wird aus dem Gluon-Verzeichnis heraus aufgerufen, so wie apply.sh es tut.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

SRC="$PATCH_DIR/userspace-backports"

echo "Sicherheits-Backports Userspace (uhttpd, dnsmasq, uclient, odhcp6c, busybox, ubus, autoupdater, sse-multiplex)"

while read -r rel; do
  dir="$(dirname "$rel")"
  pkg="$(dirname "$dir")"
  [ -d "$pkg" ] || patch_abort "Paket $pkg gibt es nicht - passt der Pfad noch zum Baum?"
  mkdir -p "$dir" || patch_abort "$dir liess sich nicht anlegen."
  if [ -f "$rel" ] && cmp -s "$SRC/$rel" "$rel"; then
    echo "  $rel: liegt bereits im Baum."
  else
    cp "$SRC/$rel" "$rel" || patch_abort "$rel liess sich nicht kopieren."
    echo "  $rel: kopiert."
  fi
done < <(cd "$SRC" && find . -type f -name '*.patch' | sed 's|^\./||' | sort)
