#!/bin/bash
#
# Legt den Paketpatch ab, den Gluon auf das Modul packages/gluon anwendet:
#   0101  autoupdater: feindliche Manifest-Antworten sofort abbrechen statt
#         aussitzen (ueberlange Zeile, endlose Antwort, zu viele Signaturen,
#         mehr als 10 Minuten fuer das Manifest,
#         Muellzeilen einmal statt je Zeile melden, Response ohne "---" als
#         "kein Manifest" melden); Begruendung im Patchkopf
#
# Aktiv seit 20.12.2026: vorbereitet am 04.10.2026, damals bewusst
# nicht in den Builds, weil der Autoupdater die Lifeline der Flotte ist.
# Freigegeben, nachdem neanderfunk-nodeplacer dieselben (strengeren) Grenzen
# fuer sein Manifest monatelang im Feld ohne Fehler genutzt hat. Zuerst nur in
# broken-Builds, Test am Testbed vor stable.
#
# Wieder abschalten: in apply.sh auskommentieren UND im Gluon-Baum
# patches/packages/gluon/0101-autoupdater-stop-reading-hostile-manifest-responses.patch
# loeschen. Die Kopie ist unversioniert, ueberlebt "git reset" und wuerde
# sonst weiter eingespielt.
#
# Laeuft in der Phase pre-update: die Datei landet unter patches/packages/gluon
# im Gluon-Baum, und "make update" spielt sie ueber scripts/patch.sh per
# "git am" auf das Modul ein.
#
# Wird aus dem Gluon-Verzeichnis heraus aufgerufen, so wie apply.sh es tut:
#   cd gluon && <dieses Repo>/package-fixes/add-gluon-autoupdater-hardening.sh

. "$(dirname "${BASH_SOURCE[0]}")/../lib-patch.sh"

echo "Gluon-Paketpatch fuer make update bereitlegen (Autoupdater-Haertung)"

AU_SRC="$PATCH_DIR/gluon-packages-autoupdater-reject-hostile-manifest.patch"
AU_DST="patches/packages/gluon/0101-autoupdater-stop-reading-hostile-manifest-responses.patch"
[ -f "$AU_SRC" ] || patch_abort "$AU_SRC fehlt."
mkdir -p "$(dirname "$AU_DST")" || patch_abort "$(dirname "$AU_DST") liess sich nicht anlegen."
if [ -f "$AU_DST" ] && cmp -s "$AU_SRC" "$AU_DST"; then
  echo "  $AU_DST: liegt bereits im Baum."
else
  cp "$AU_SRC" "$AU_DST" || patch_abort "$AU_DST liess sich nicht anlegen."
  echo "  $AU_DST: kopiert."
fi
