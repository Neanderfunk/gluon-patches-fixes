#!/bin/bash
#
# gluon-mesh-vpn-core: DNS-Anfragen des Mesh-VPN an ::1 abweisen, damit nur
# die DNS-Server des WAN antworten. Bisher gewinnt der DNS aus dem Mesh, und
# sagt der NXDOMAIN, findet der VPN-Client keinen Broker, obwohl der DNS am
# WAN den Namen kennt. Messwerte im Patchkopf.
#
# Gehoert zusammen mit 101-tunneldigger-wait-for-ipv4.patch
# (tunneldigger-reinit-backoff.sh): Ohne den sucht tunneldigger ohne WAN
# dauernd vergeblich und schreibt rund 380 Logzeilen pro Minute.
#
# Wird aus dem Gluon-Verzeichnis heraus aufgerufen, so wie apply.sh es tut.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

echo "gluon-mesh-vpn-core: DNS des Mesh-VPN auch ueber ::1 vom Mesh fernhalten"

apply_patch "$PATCH_DIR/mesh-vpn-dns-ipv6.patch" \
  "package/gluon-mesh-vpn-core/luasrc/lib/gluon/upgrade/500-mesh-vpn" \
  "mesh_vpn_dns6"
