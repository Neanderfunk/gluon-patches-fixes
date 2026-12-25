#!/bin/bash
#
# Legt den Paketpatch ab, den Gluon auf das Modul packages/gluon anwendet:
#   0110  Paket respondd heisst respondd-neander; Begruendung im Patchkopf
#
# Laeuft in der Phase pre-update: "make update" spielt die Datei per "git am"
# auf das Modul ein und installiert danach die Feeds, das Verzeichnis muss dann
# schon den neuen Namen haben. Die Abhaengigkeiten der anderen Pakete stellt
# respondd-umbenennen.sh in der Phase post-update um; keins ohne das andere.
#
# Wird aus dem Gluon-Verzeichnis heraus aufgerufen, so wie apply.sh es tut:
#   cd gluon && <dieses Repo>/package-fixes/add-gluon-respondd-neander.sh

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

echo "Gluon-Paketpatch fuer make update bereitlegen (respondd-neander)"

SRC="$PATCH_DIR/gluon-packages-respondd-neander.patch"
DST="patches/packages/gluon/0110-respondd-rename-to-respondd-neander.patch"
[ -f "$SRC" ] || patch_abort "$SRC fehlt."
mkdir -p "$(dirname "$DST")" || patch_abort "$(dirname "$DST") liess sich nicht anlegen."
if [ -f "$DST" ] && cmp -s "$SRC" "$DST"; then
  echo "  $DST: liegt bereits im Baum."
else
  cp "$SRC" "$DST" || patch_abort "$DST liess sich nicht anlegen."
  echo "  $DST: kopiert."
fi
