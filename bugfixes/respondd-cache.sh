#!/bin/bash
#
# respondd: den Cache wieder wirksam machen. Die Dateien mit den Cache-Zeiten
# liegen in Gluon seit 2018 in einem Verzeichnis, in dem respondd nicht
# sucht. Einzelheiten und Zeiten im Patchkopf.
#
# Aendert Dateien aus Gluons eigenem package/, die "make update" nicht
# anfasst; Phase post-update.
#
# Wird aus dem Gluon-Verzeichnis heraus aufgerufen, so wie apply.sh es tut.

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

echo "gluon-respondd: Cache-Zeiten nach /usr/lib/respondd"

apply_patch "$PATCH_DIR/respondd-cache.patch" \
  "package/gluon-respondd/files/usr/lib/respondd/statistics.cache" \
  '^2000$'
