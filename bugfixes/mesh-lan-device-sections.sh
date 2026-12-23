#!/bin/bash
#
# gluon-core: Mesh am LAN mit mehreren Ports: isolate in den vorhandenen
# device-Abschnitt des Ports setzen statt einen zweiten anzulegen. Ohne den
# Patch fallen die LAN-Ports bei jedem Netz-Reload aus der Bridge, wenn das
# Board eine LAN-MAC setzt. Einzelheiten im Patchkopf.
#
# Aendert eine Datei aus Gluons eigenem package/, die "make update" nicht
# anfasst; Phase post-update.
#
# Wird aus dem Gluon-Verzeichnis heraus aufgerufen, so wie apply.sh es tut.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

echo "gluon-core: ein device-Abschnitt je LAN-Port"
apply_patch "$PATCH_DIR/mesh-lan-device-sections.patch" \
  "package/gluon-core/luasrc/lib/gluon/upgrade/210-interface-mesh" \
  'device_sections'
