# Gluon-Patches: Fehlerbehebungen

*Patches für Gluon v2026.1.x / OpenWrt 25.12, die Systemverhalten unabhängig
vom Gerät korrigieren: Entlastung für 64-MB-Geräte, Boot-Stillstände,
tunneldigger-Retries, Config-Mode-Wizard, Paketpatches, Sicherheits-Backports
und disable_manifest() für image-customization.lua. Im Einsatz bei Freifunk im
Neanderland (Neanderfunk). Jedes Skript lässt sich einzeln nutzen; `apply.sh`
wendet alle in der richtigen Reihenfolge an.*

Korrekturen am Systemverhalten, unabhängig vom Gerät. Nichts davon hängt an
den Paketen oder der Site-Konfiguration von Neanderfunk.

**Stand 27.12.2026:** Alle Skripte laufen auf Gluon v2026.1.x `791f377a` plus
OpenWrt v25.12.7 durch. Alle 26 Targets von Neanderfunk bauen mit diesem Branch
(Stand 25.12.2026), seit dem 26.12.2026 läuft er auf Testgeräten.

Die Branches folgen Gluon: dieser Branch `v2026.1.x` passt zu Gluon v2026.1.x
(OpenWrt 25.12, Kernel 6.12); `v2025.1.x` zu Gluon v2025.1.x (OpenWrt 24.10,
Kernel 6.6); `v2023.2.x` zu Gluon v2023.2.x (OpenWrt 23.05,
Kernel 5.15), `v2021.1.x` zu Gluon v2021.1.x (OpenWrt 19.07).

## Anwenden

Alles auf einmal, aus dem Gluon-Verzeichnis:

```
cd gluon
<dieses Repo>/apply.sh pre-update
make update
<dieses Repo>/apply.sh post-update
```

`pre-update` legt Dateien unter `patches/packages` im Gluon-Baum ab, die
`make update` per `git am` auf die Paket-Module einspielt, und ändert Gluons
eigene Skripte, die schon vor den post-update-Patches gebraucht werden
(`build/disable-manifest.sh`, `build/feed-packages.sh`: ein `make clean` wertet
`image-customization.lua` bereits aus). Alles andere läuft danach, weil `make update` die Module neu
aufsetzt.

Einzeln: das Skript samt seiner Patchdateien und `lib-patch.sh` kopieren,
Struktur `<gruppe>/…` und `lib-patch.sh` eine Ebene darüber beibehalten, und
aus dem Gluon-Verzeichnis aufrufen, etwa `cd gluon && <repo>/lowmem/sysctl-no-watermark-boost-64mb.sh`.
Die Skripte sind idempotent: Ist ein Patch schon drin, melden sie das und
machen weiter. Scheitert einer, brechen sie mit Fehler ab.

## Inhalt

| Skript | Phase | Zweck | Herkunft, Ende |
| --- | --- | --- | --- |
| `package-fixes/add-gluon-airtime-plausible.sh` | pre-update | respondd-module-airtime: busy/rx/tx größer als active weglassen (mt76 meldet untergelaufene Survey-Zähler, Karten zeigen sonst Kanalauslastung weit über 100 %) | |
| `package-fixes/add-gluon-autoupdater-hardening.sh` | pre-update | Autoupdater: feindliche Manifest-Responses sofort abbrechen statt bis zum Timeout (300 s) aussitzen: überlange Zeile, Response über 1 MiB, mehr als 64 Signaturen; der ganze Manifest-Download hat höchstens 10 Minuten (seit 26.12.2026), sonst hält ein tröpfelnder Mirror den Lauf und das Lock beliebig lange fest; Müllzeilen im Signaturbereich einmal je Lauf melden statt je Zeile; eine Response ohne `---` als „kein Manifest“ melden. Gültige Manifeste unverändert. Aktiv seit 20.12.2026, vorher vorbereitet und bewusst nicht in den Builds; Grundlage sind dieselben Grenzen in neanderfunk-nodeplacer, die im Feld ohne Fehler laufen. Zum Abschalten auch die Kopie unter `patches/packages/gluon/0101-…` im Gluon-Baum löschen | eigene Vorarbeit; upstream main und unser Pin (packages `5542558`, Gluon ac283dfb) haben die Stellen unverändert, kein Upstream-Fix (Stand 04.10.2026; am 26.12.2026 auch in packages `09b9b88` unverändert, offen ist [packages#292](https://github.com/freifunk-gluon/packages/pull/292) mit denselben Grenzen für Signaturen und Dauer; zwischen `43eb729` und `5542558` nur README-Änderungen). Gebaut für mipsel_24kc (+384 Byte, Stand 04.10.); mit der `---`-Prüfung am 20.12.2026 für aarch64 übersetzt (-Wall ohne Warnung), Parser-Grenzen im Host-Test geprüft; mit der Frist am 26.12.2026 auf dem PC mit den Bibliotheken des 2026.1-Pins gebaut und in 13 Fällen gegen einen Testserver geprüft (überlange Zeile, 20000 Signaturen, endlose und tröpfelnde Response, echtes Stable-Manifest, langsames Image, SIGTERM); Test am Gerät steht aus |
| `package-fixes/add-gluon-respondd-neander.sh` | pre-update | Gluons Paket `respondd` heißt `respondd-neander`. Im Paket-Feed von OpenWrt liegt ein gleichnamiges mit höherer Versionsnummer (2019.05.01 gegen 1), `apk upgrade` würde es auf dem Knoten dagegen tauschen. Programm und Pfad bleiben | nur zusammen mit `respondd-umbenennen.sh` |
| `package-fixes/respondd-umbenennen.sh` | post-update | stellt alle Pakete um, die `respondd` brauchen, und bricht den Bau ab, wenn eines übrig bleibt. Sonst nähme der Bau dafür das respondd aus dem OpenWrt-Feed | nur zusammen mit `add-gluon-respondd-neander.sh` |
| `bugfixes/tunneldigger-reinit-backoff.sh` | pre-update | tunneldigger: Reinit mit Pause, kein modprobe für ein fehlendes mesh-vpn. Vorbereitet, aber nicht aktiv: `101-tunneldigger-wait-for-ipv4.patch`, ohne IPv4-Adresse am WAN keine Brokersuche (Client aus dem packages-Feed, unverändert 2021-03-08) | |
| `bugfixes/perl-no-parallel.sh` | pre-update | perl im packages-Feed seriell bauen: parallel scheitert es sporadisch an einer Race Condition (openwrt/packages#8238), kommt über `ALL_NONSHARED` in jeden Bau | Patch aus Gluon v2023.2.x (Martin Weinelt), für 24.10 neu erzeugt, passt auf 25.12 (dort weiter `PKG_BUILD_PARALLEL:=1`); entfällt, wenn upstream seriell baut |
| `lowmem/limit-wireless-buffers.sh` | post-update | WLAN-Puffer auch oberhalb 128 MB auf 2 MB deckeln (8f38662f ist in 2025.1 enthalten, übrig bleibt unsere Abweichung) | |
| `lowmem/sysctl-no-watermark-boost-64mb.sh` | post-update | kein Watermark-Boost auf 64-MB-Geräten | |
| `lowmem/kernel-swap.sh` | post-update | `KERNEL_SWAP` auf ath79-generic, ramips-mt76x8, ramips-mt7620 wieder an (Gluon 2025.1 schaltet ihn in `targets/generic` ab, zram-swap lief ins Leere) | |
| `lowmem/zsmalloc-chain-size.sh` | post-update | `CONFIG_ZSMALLOC_CHAIN_SIZE` 4 statt 8 (`generic/config-6.12`). Mit so wenig Daten wie auf 64-MB-Geräten ist fast jede Kette in zsmalloc angebrochen: am TL-WR1043ND v2 belegten 715 KiB komprimierte Daten 2500 KiB RAM | eigene Änderung (26.12.2026). In QEMU mit Linux 6.12.122 bei gleicher Menge 1148 statt 1932 KiB, auch mit vollem zram etwas weniger. Bis Linux 6.2 waren 4 Seiten fest. Am Gerät noch nicht getestet |
| `lowmem/squashfs-read-page.sh` | post-update | squashfs legt den Lesepuffer `read_page` nicht mehr an, den es mit `SQUASHFS_FILE_DIRECT` (Vorgabe von OpenWrt) nie benutzt. Spart 256 KiB RAM mit einer CPU, 1 MiB mit vier | vier unveränderte Upstream-Commits aus Linux 6.14 (78188dd1d24b, 49ff29240ebb, f5cc08737507, d7147a33570c), weder in 6.6.y noch in 6.12.y (Stand 26.12.2026). In QEMU mit Linux 6.12.122 und dem Rootfs des TL-WR1043ND v2 geprüft, auch unter Speicherdruck. Am Gerät noch nicht getestet. Entfällt mit einem Kernel ab 6.14 |
| `bugfixes/sysctl-firmware-no-sysfs-fallback.sh` | post-update | kein sysfs-Fallback für fehlende Firmware (sonst 60 s Boot-Stillstand) | |
| `lowmem/sysctl-64m-min-free.sh` | post-update | Gluons 64-MB-sysctl (seit Gluon ac283dfb wirksam) **ohne** `vm.min_free_kbytes=2048` (bricht ath10k unter WLAN-Last) | eigene Aenderung auf Gluon 4820b0b0 (c6ac8914) |
| `gluon-config-mode/wizard-save-only.sh` | post-update | Wizard mit „Speichern“ ohne Neustart, Warnung beim Verlassen | |
| `gluon-config-mode/wizard-save-lock.sh` | post-update | nur ein „Speichern & Neustarten“ gleichzeitig | |
| `gluon-config-mode/outdoor-schalter.sh` | post-update | Outdoor-Schalter unabhängig von `preserve_channels` | |
| `lowmem/state-check-shell.sh` | post-update | gluon-state-check als Shell statt Lua | |
| `lowmem/tunneldigger-watchdog-shell.sh` | post-update | tunneldigger-watchdog als Shell statt Lua; seit 2025.1 im Paket `ff-mesh-vpn-tunneldigger` der community-packages | |
| `bugfixes/mesh-vpn-dns-ipv6.sh` | nicht aktiv | DNS-Anfragen des Mesh-VPN an `::1` abweisen. Gluon leitet nur `127.0.0.1` auf den DNS am WAN um, über `::1` antwortet der DNS aus dem Mesh und gewinnt; sagt er NXDOMAIN, findet das VPN keinen Broker. Nicht in den Builds (28.12.2026): Ist der DNS am WAN gesperrt, kommt das VPN heute über den DNS aus dem Mesh hoch, mit dem Patch nicht mehr. Nur zusammen mit `101-tunneldigger-wait-for-ipv4.patch` einschalten. In der VM getestet, am Gerät noch nicht | eigener Fix (28.12.2026); Gluon main und v2025.1.x haben dieselbe Regel nur für IPv4 |
| `bugfixes/mesh-lan-device-sections.sh` | post-update | Mesh am LAN mit mehreren Ports: `isolate` kommt in den vorhandenen device-Abschnitt des Ports statt in einen zweiten. Sonst fallen die LAN-Ports bei jedem Netz-Reload kurz aus der Bridge und verlieren die MAC aus `board.json` | eigener Fix (23.12.2026), gefunden am Mercusys MR80X v2; Gluon main und v2025.1.x sind am 23.12.2026 unverändert betroffen |
| `bugfixes/respondd-cache.sh` | post-update | respondd: Die Dateien mit den Cache-Zeiten liegen in Gluon in `/lib/gluon/respondd`, gesucht werden sie in `/usr/lib/respondd`. Der Cache greift deshalb nicht, jede Anfrage rechnet alles neu. Der Patch legt sie um: `nodeinfo` 60 s (Gluon: 300 s), `statistics` 2 s (Gluon: 5 s, damit zeigte die Statusseite bei jeder zweiten Abfrage leere Datenraten), `neighbours` 10 s | Fehler seit Gluon 5e086da6 (08.03.2018), in main noch offen (Stand 22.12.2026). respondd aus gluon-packages 5542558 für x86_64 (musl) übersetzt und mit einem Zählmodul gemessen: 200 Abfragen hintereinander lösen eine Auswertung aus statt 200, Abstand der Werte bei Abfrage alle 3 s konstant 3 s. Kein Gerätetest |
| `bugfixes/wifi-country-wait.sh` | post-update | WLAN-Skript von OpenWrt (`mac80211.sh`, seit 25.12 in ucode): Länderkennung wieder vor dem Start der Interfaces setzen. Das Skript fragt nach `country`, das heißt dort aber schon `country_code`, `iw reg set` lief deshalb nie. Dazu wie bis 24.10 nur setzen, wenn die Kennung noch nicht gilt, und danach eine Sekunde warten. Sonst können Radios mit der Grenze der weltweiten Regdomain starten (2.4 GHz: 20 dBm) und dabei bleiben, und auf Kanal 13 startet das Mesh gar nicht (am D-Link M60 gemessen) | Abfrage nach OpenWrt 56d466a75d (main seit 16.07.2026, in openwrt-25.12 am 26.12.2026 noch nicht), Rest eigener Fix. Gefunden am Genexis EX400 (20 statt 21 dBm). Am EX400 geprüft: nach dem Neustart von selbst 21 dBm. Die Fassung in 7e1c47f3 war wirkungslos |
| `bugfixes/netifd-dynamic-readd.sh` | post-update | netifd: ein dynamisches Interface, das während seines Abbaus neu angemeldet wird, nicht löschen. Sonst fehlt auf x86-Knoten mit mehreren Mesh-Karten nach den meisten Starts das Mesh über Kabel, unter 2025.1 ebenso | Teil von netifd e2f28e5ec0a8 (02.07.2026), fehlt in openwrt-24.10 und openwrt-25.12. In einer x86-VM mit drei Mesh-Karten geprüft: 10 von 10 Starts in Ordnung, ohne Patch 2 von 10. Auf echter Hardware noch nicht geprüft |
| `security/check-openwrt-stand.sh` | post-update | patcht nichts: bricht ab, wenn der OpenWrt-Stand die Sicherheitsfixe für dnsmasq (bis 036), uhttpd (f6c2fcfa) und den IPv6-conntrack (Kernel ab 6.12.119) nicht enthält. Gluon v2026.1 selbst reicht dafür nicht, der dnsmasq-Satz ist dort unvollständig | OpenWrt v25.12.7 (`28b2ec11`) erfüllt alle drei |
| `security/batman-adv-fixes.sh` | post-update | batman-adv 2025.4: zwei Upstream-Fixes, die in openwrt-25.12 fehlen (TT-Race 742a0e35, BLA lasttime d0ded7c5). Keine CVE | `patch -F0` auf 2025.4 hinter allen Patches von routing bfe1c696 und Gluon; gebaut 26.12.2026 |
| `security/mt76-rx-fixes.sh` | post-update | mt76: zehn Fixe. 950-954 sind RX-Prüfungen: drei von Felix Fietkau (29.11.2026, Cc stable), 025dd5b2 verwirft ein erstes Fragment ohne vollständigen Ethernet-Kopf (Pfad für 802.11s-Mesh), b44e6b26 verwirft auf mt7915/MT7981/MT7986 Rahmen mit hdr_gap hinter den linearen Daten, 5b73860d macht beides im mt7615-Treiber (MT7613/MT7663, MT7629). Dazu fb048281 (Maoyi Xie, 30.11.) mit dem hdr_gap-Fix für mt7603 (MT7628/MT7688) und 27a48eed (Jiale Yao, 25.09.), der in mt76x02 (MT7612/MT7610) die Polsterlängen aus dem Deskriptor gegen die Rahmenlänge prüft. Ohne Fix BUG() oder Schreiben vor `skb->head`. Seit 20.12.2026 außerdem: 955 0cee182b (mt7915: erstes Fragment nur mit Station dahinter), 956 124a0822 (mt7915: Use-after-free beim Entfernen einer Station), 957 7474835f (MT7663: Gruppenverkehr bleibt sonst stehen, wenn die letzte Station im Stromsparmodus geht; u.a. Archer C50 v6, WR902AC v4, Xiaomi 4A 100M intl v2), 958 db325d8a (mt76x02: erster verschlüsselter Rahmen nicht mit PN 0). Seit 21.12.2026: 959 6a2f1454 (A-MSDU-Teile verwerfen, wenn die Station inzwischen abgemeldet ist; Use-after-free im gemeinsamen RX-Pfad, wirkt für mt7915/MT7981/MT7986 und mt7615/MT7613/MT7663, in allen WLANs). Keine CVE; Anlass für 950-954 war die Prüfung zu CVE-2026-79062, die nur den MediaTek-Herstellertreiber trifft | 950-958 unveränderte Cherry-picks, 959 rückportiert (nur Kontext angepasst, geänderte Zeilen wie im Original), als Paketpatches 950-959, `patch -F0` hinter allen 100 Paketpatches von OpenWrt 28b2ec11 und Gluon v2026.1 auf mt76 39c960c3 (openwrt-25.12), dort ist keiner enthalten; gebaut 26.12.2026. In OpenWrt main alle seit 17.12.2026. Das Skript bricht ab, sobald 25.12 mt76 anhebt |
| `build/disable-manifest.sh` | pre-update | `disable_manifest()` in image-customization.lua: Images bauen, aber nicht ins Autoupdater-Manifest. Für Geräte, deren Compat-Level mit OpenWrt 24.10 einen Major-Sprung macht (bei uns Linksys E8450 UBI); sysupgrade lehnte das Image sonst stündlich ab | erster Anlass waren die EdgeRouter X, inzwischen migriert |
| `build/feed-packages.sh` | pre-update | `feed_packages()` in image-customization.lua: Pakete als Modul bauen und in den Paketfeed legen, aber in kein Image. Knoten können sie mit `apk add` nachinstallieren. Muss nach `build/disable-manifest.sh` laufen | Seit 29.12.2026. Mit `make config` für x86-64 und qualcommax-ipq50xx geprüft: Es ändern sich nur das Paket und seine Abhängigkeit, beide auf `=m`, die Paketlisten der Geräte bleiben gleich |
| `bugfixes/dnsmasq-no-dnssec.sh` | pre-update | dnsmasq-full ohne DNSSEC: spart `libnettle8` und `libgmp10`, rund 460 KB squashfs und damit ebenso viel Overlay auf 8-MB-NOR-Geräten | Gluon schaltet die übrigen dnsmasq-full-Optionen schon ab, DNSSEC nicht |

## Abhängigkeiten

* `gluon-config-mode/wizard-save-lock.sh` setzt `wizard-save-only.sh` voraus.
* pre-update-Skripte wirken nur, wenn danach `make update` läuft.
* `lowmem/tunneldigger-watchdog-shell.sh` braucht die
  [community-packages](https://github.com/freifunk-gluon/community-packages)
  als Site-Feed (Paket `ff-mesh-vpn-tunneldigger`), unter beliebigem Namen.
* Die übrigen Skripte sind voneinander unabhängig.

## Entfernt

Gegenüber `v2025.1.x` (25.12.2026), jeweils weil Gluon v2026.1 oder OpenWrt
v25.12.7 die Änderung selbst mitbringt:

| Skript | enthalten seit |
| --- | --- |
| `bugfixes/wired-hop-penalty.sh` | Gluon d62b48df |
| `package-fixes/add-gluon-simple-tc-burst.sh` | gluon-packages 66d6daaf |
| `security/uhttpd-header-limit.sh` | uhttpd f6c2fcfa, Quellstand 2026-11-05 |
| `security/dnsmasq-fixes.sh` | OpenWrt ff0eef3370, in v25.12.7 |
| `security/kernel-ipv6-conntrack-nhoff.sh` | Linux 6.12.119 (25.12.7: 6.12.122) |
| `security/batman-adv-fixes.sh`, zwei von vier | routing openwrt-25.12, Paketpatches 0097 und 0098 |
| `gluon-config-mode/wifi-txpower-save.sh` | Gluon v2026.1.x 71ce4b46 (freifunk-gluon/gluon#3904, Backport #3907), Pin ab 791f377a |
| `bugfixes/dnsmasq-variant-marker.sh` (nur in diesem Zweig) | Gluon v2026.1.x 11b2b8a3 (freifunk-gluon/gluon#3905, Backport #3906), Pin ab 791f377a |

Gegenüber `v2023.2.x` (27.09.2026): `package-fixes/add-ffac-package-patches.sh`
mit `ffac-packages.patch`. Das Paket `ffac-mt7915-maxinactivity` gibt es unter
2025.1 nicht mehr (die ffac-Pakete sind in die community-packages gewandert,
dort liegt nur `ffac-mt7915-hotfix`).

## Herkunft und Lizenz

Herausgelöst aus Neanderfunk/FirmwareConfigs (bis September 2026
Neanderfunk/firmware), Stand `851194f217a7fb165d101ed9c7b12a2597a9029e`,
Verzeichnis `patches/`. Die Geschichte der einzelnen Dateien steht dort.
`package-fixes/add-gluon-airtime-plausible.sh` ist der Airtime-Teil des dortigen
`build/add-gluon-package-patches.sh`.

`lib-patch.sh` ist eine Kopie; jedes Patch-Repo trägt seine eigene, damit es
allein nutzbar bleibt.

Skripte (`apply.sh`, `lib-patch.sh`, `*/*.sh`): BSD-3-Clause, siehe
`LICENSE`. Patchdateien stehen unter der Lizenz des Projekts, das sie
ändern: Gluon BSD-2-Clause, OpenWrt, die Paketfeeds und Linux in der Regel
GPL-2.0.
