#!/bin/bash
#
# apply.sh <pre-update|post-update>
#
# Wendet die Patches dieses Repos auf einen Gluon-Baum an, in fester
# Reihenfolge. Aufruf aus dem Gluon-Verzeichnis, einmal je Phase:
#
#   cd gluon
#   <dieses Repo>/apply.sh pre-update     vor  "make update"
#   make update
#   <dieses Repo>/apply.sh post-update    nach "make update"
#
# pre-update legt Dateien unter patches/openwrt oder patches/packages im
# Gluon-Baum ab, die "make update" per "git am" auf die Module einspielt.
# Alles andere, insbesondere jeder Patch am OpenWrt-Baum, gehoert nach
# post-update: "make update" setzt die Module neu auf.
#
# Bricht beim ersten fehlgeschlagenen Skript ab. Einzelne Skripte lassen sich
# genauso allein aufrufen; die Reihenfolge unten ist nur dort wichtig, wo die
# README eine Abhaengigkeit nennt.

set -o errexit -o nounset -o pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PRE_UPDATE=(
  bugfixes/tunneldigger-reinit-backoff.sh       # tunneldigger: Reinit mit Pause, kein modprobe
  security/batman-adv-2024.3.sh                 # batman-adv/batctl 2024.3 + Fixes aus openwrt-24.10 (Modulpatch)
)

POST_UPDATE=(
  lowmem/limit-wireless-buffers.sh              # WLAN-Puffer nach RAM, 32 MB: 256 KiB
  lowflash/squashfs-1024-tiny.sh                # ar71xx-tiny: squashfs 1024 KiB, ~73 KiB Flash weniger
  lowflash/zram-lzo-only.sh                     # kmod-zram ohne ungenutztes lz4, ~13 KiB Flash weniger
  lowflash/upgrade-helpers-tiny.sh              # ar71xx/tiny ohne Upgrade-Helfer fremder Boardfamilien, ~6 KiB
  security/userspace-backports.sh               # uhttpd, dnsmasq EDNS, uclient, odhcp6c, busybox, ubus, autoupdater (+Haertung), sse-multiplex
  security/dropbear-2020.81.sh                  # dropbear 2020.81 aus 21.02: ed25519, ohne ECDSA, Failsafe -f fuer setup-mode
  security/kernel-ipv6-conntrack-nhoff.sh       # Kernel 4.14: IPv6-conntrack Next-Header-Offset (CVE-2026-139281, Linux 48d522b65fb0)
  gluon-config-mode/wizard-save-only.sh         # Wizard: Speichern ohne Neustart (XHTML-Fassung)
  gluon-config-mode/wizard-save-lock.sh         # Wizard: nur ein Speichern gleichzeitig (nach save-only)
)

PHASE="${1:-}"
case "$PHASE" in
  pre-update)  LISTE=( "${PRE_UPDATE[@]}" ) ;;
  post-update) LISTE=( "${POST_UPDATE[@]}" ) ;;
  *)
    echo "Aufruf: $0 pre-update|post-update (aus dem Gluon-Verzeichnis)" >&2
    exit 2
    ;;
esac

if [ ! -f Makefile ] || [ ! -f modules ] || [ ! -d package ]; then
  echo "apply.sh: $(pwd) sieht nicht nach einem Gluon-Verzeichnis aus." >&2
  exit 2
fi

echo "$(basename "$REPO_DIR"): Phase $PHASE, ${#LISTE[@]} Skript(e)"
for SKRIPT in "${LISTE[@]}"; do
  [ -x "$REPO_DIR/$SKRIPT" ] || { echo "apply.sh: $SKRIPT fehlt oder ist nicht ausfuehrbar." >&2; exit 1; }
  echo "== $SKRIPT"
  # Subshell: ein cd im Skript (etwa nach openwrt) betrifft das naechste nicht.
  ( "$REPO_DIR/$SKRIPT" ) || { echo "apply.sh: $SKRIPT fehlgeschlagen." >&2; exit 1; }
done
