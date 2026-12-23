# Gluon-Patches: Fehlerbehebungen

*Patches für Gluon v2025.1.x / OpenWrt 24.10, die Systemverhalten unabhängig
vom Gerät korrigieren: Entlastung für 64-MB-Geräte, Boot-Stillstände,
tunneldigger-Retries, Config-Mode-Wizard, Paketpatches, Sicherheits-Backports
und disable_manifest() für image-customization.lua. Im Einsatz bei Freifunk im
Neanderland (Neanderfunk). Jedes Skript lässt sich einzeln nutzen; `apply.sh`
wendet alle in der richtigen Reihenfolge an.*

Korrekturen am Systemverhalten, unabhängig vom Gerät. Nichts davon hängt an
den Paketen oder der Site-Konfiguration von Neanderfunk.

Die Branches folgen Gluon: dieser Branch `v2025.1.x` passt zu Gluon v2025.1.x
(OpenWrt 24.10, Kernel 6.6); `v2023.2.x` zu Gluon v2023.2.x (OpenWrt 23.05,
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
(`build/disable-manifest.sh`: ein `make clean` wertet `image-customization.lua`
bereits aus). Alles andere läuft danach, weil `make update` die Module neu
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
| `package-fixes/add-gluon-autoupdater-hardening.sh` | pre-update | Autoupdater: feindliche Manifest-Responses sofort abbrechen statt bis zum Timeout (300 s) aussitzen: überlange Zeile, Response über 1 MiB, mehr als 64 Signaturen; Müllzeilen im Signaturbereich einmal je Lauf melden statt je Zeile; eine Response ohne `---` als „kein Manifest“ melden. Gültige Manifeste unverändert. Aktiv seit 20.12.2026, vorher vorbereitet und bewusst nicht in den Builds; Grundlage sind dieselben Grenzen in neanderfunk-nodeplacer, die im Feld ohne Fehler laufen. Zum Abschalten auch die Kopie unter `patches/packages/gluon/0101-…` im Gluon-Baum löschen | eigene Vorarbeit; upstream main und unser Pin (packages `5542558`, Gluon ac283dfb) haben die Stellen unverändert, kein Upstream-Fix (Stand 04.10.2026, zwischen `43eb729` und `5542558` nur README-Änderungen). Gebaut für mipsel_24kc (+384 Byte, Stand 04.10.); mit der `---`-Prüfung am 20.12.2026 für aarch64 übersetzt (-Wall ohne Warnung), Parser-Grenzen im Host-Test geprüft; Test am Gerät steht aus |
| `package-fixes/add-gluon-simple-tc-burst.sh` | pre-update | simple-tc: Burst des Ingress-Policers für 50 ms der Rate statt fest 10 KiB. Mit eingeschalteter Bandbreitenbegrenzung blieb TCP sonst bei rund einem Viertel der eingestellten Rate (seit Jahren bekannt). Wirkt nur, wo die Begrenzung an ist; in der Site ist sie aus | gluon-packages 66d6daaf (Florian Maurer), in Gluon main seit 15.12.2026, nicht in v2025.1.x. `git am` hinter 0100 und 0101 auf 5542558, mit OpenWrt-gcc 14.3 ohne Warnung übersetzt, kein Gerätetest. Zum Abschalten auch die Kopie `patches/packages/gluon/0102-…` im Gluon-Baum löschen |
| `bugfixes/tunneldigger-reinit-backoff.sh` | pre-update | tunneldigger: Reinit mit Pause, kein modprobe für ein fehlendes mesh-vpn (Client aus dem packages-Feed, unverändert 2021-03-08) | |
| `bugfixes/perl-no-parallel.sh` | pre-update | perl im packages-Feed seriell bauen: parallel scheitert es sporadisch an einer Race Condition (openwrt/packages#8238), kommt über `ALL_NONSHARED` in jeden Bau | Patch aus Gluon v2023.2.x (Martin Weinelt), für 24.10 neu erzeugt; entfällt, wenn upstream seriell baut |
| `lowmem/limit-wireless-buffers.sh` | post-update | WLAN-Puffer auch oberhalb 128 MB auf 2 MB deckeln (8f38662f ist in 2025.1 enthalten, übrig bleibt unsere Abweichung) | |
| `lowmem/sysctl-no-watermark-boost-64mb.sh` | post-update | kein Watermark-Boost auf 64-MB-Geräten | |
| `lowmem/kernel-swap.sh` | post-update | `KERNEL_SWAP` auf ath79-generic, ramips-mt76x8, ramips-mt7620 wieder an (Gluon 2025.1 schaltet ihn in `targets/generic` ab, zram-swap lief ins Leere) | |
| `bugfixes/sysctl-firmware-no-sysfs-fallback.sh` | post-update | kein sysfs-Fallback für fehlende Firmware (sonst 60 s Boot-Stillstand) | |
| `lowmem/sysctl-64m-min-free.sh` | post-update | Gluons 64-MB-sysctl (seit Gluon ac283dfb wirksam) **ohne** `vm.min_free_kbytes=2048` (bricht ath10k unter WLAN-Last) | eigene Aenderung auf Gluon 4820b0b0 (c6ac8914) |
| `gluon-config-mode/wizard-save-only.sh` | post-update | Wizard mit „Speichern“ ohne Neustart, Warnung beim Verlassen | |
| `gluon-config-mode/wizard-save-lock.sh` | post-update | nur ein „Speichern & Neustarten“ gleichzeitig | |
| `gluon-config-mode/outdoor-schalter.sh` | post-update | Outdoor-Schalter unabhängig von `preserve_channels` | |
| `gluon-config-mode/wifi-txpower-save.sh` | post-update | Sendeleistung aus den Erweiterten Einstellungen kommt wirklich in `/etc/config/wireless` (`uci:save('wireless')` vor `gluon-reconfigure`, committet von 998-commit) | Fehler aus Gluon 2025.1: dort wird nur noch gluon committet; upstream main/v2025.1.x noch offen (Stand 03.10.2026); am WDR3600 nachgestellt und mit Patch validiert |
| `lowmem/state-check-shell.sh` | post-update | gluon-state-check als Shell statt Lua | |
| `lowmem/tunneldigger-watchdog-shell.sh` | post-update | tunneldigger-watchdog als Shell statt Lua; seit 2025.1 im Paket `ff-mesh-vpn-tunneldigger` der community-packages | |
| `bugfixes/wired-hop-penalty.sh` | post-update | Kabel-Mesh: `gluon_wired` meldet `hop_penalty` nicht als Option an, die Hop-Penalty am Kabel bleibt sonst immer 0 (WLAN und VPN nicht betroffen) | Fehler aus Gluon 0c30629 (PR #3454, Merge 9143b02): der PR meldet die Option nur in `gluon_mesh` an; kein Backport, sondern die fehlende Zeile. Upstream in v2025.1.x seit d62b48df (11.12.2026), nach unserem Pin ac283dfb; beim Gluon-Bump raus. Ab d62b48df überspringt sich das Skript mit einem Hinweis |
| `bugfixes/mesh-lan-device-sections.sh` | post-update | Mesh am LAN mit mehreren Ports: `isolate` kommt in den vorhandenen device-Abschnitt des Ports statt in einen zweiten. Sonst fallen die LAN-Ports bei jedem Netz-Reload kurz aus der Bridge und verlieren die MAC aus `board.json` | eigener Fix (23.12.2026), gefunden am Mercusys MR80X v2; Gluon main und v2025.1.x sind am 23.12.2026 unverändert betroffen |
| `bugfixes/respondd-cache.sh` | post-update | respondd: Die Dateien mit den Cache-Zeiten liegen in Gluon in `/lib/gluon/respondd`, gesucht werden sie in `/usr/lib/respondd`. Der Cache greift deshalb nicht, jede Anfrage rechnet alles neu. Der Patch legt sie um: `nodeinfo` 60 s (Gluon: 300 s), `statistics` 2 s (Gluon: 5 s, damit zeigte die Statusseite bei jeder zweiten Abfrage leere Datenraten), `neighbours` 10 s | Fehler seit Gluon 5e086da6 (08.03.2018), in main noch offen (Stand 22.12.2026). respondd aus gluon-packages 5542558 für x86_64 (musl) übersetzt und mit einem Zählmodul gemessen: 200 Abfragen hintereinander lösen eine Auswertung aus statt 200, Abstand der Werte bei Abfrage alle 3 s konstant 3 s. Kein Gerätetest |
| `security/uhttpd-header-limit.sh` | post-update | uhttpd: höchstens 100 Header / 16 KiB je Request, sonst 431. Ohne Grenze Speicher-DoS über Port 80 aus Client-Netz und Mesh, ohne Anmeldung (GHSA-vhx4-3p5q-m59q) | openwrt/uhttpd `f6c2fcfa` unverändert als Paketpatch 0018; in openwrt-25.12 und main enthalten, in openwrt-24.10 seit 2d037a0d (06.12.2026), also nach unserem OpenWrt-Pin 34fa4b1a. Entfällt beim nächsten OpenWrt-Bump von Gluon, das Skript bricht dann ab |
| `security/batman-adv-fixes.sh` | post-update | batman-adv 2024.3: vier Upstream-Fixes, die in openwrt-24.10 fehlen (TT-Race 742a0e35, BLA lasttime d0ded7c5, BLA Double Free 9c7a6f34, kein WARN_ON bei orig_ifinfo-Allokationsfehler 745e4677). Keine CVE | dieselben Dateien wie v2021.1.x; fuzz 0 auf routing 00619bc7, Kompilierprobe Linux 6.6.144 x86_64 |
| `security/kernel-ipv6-conntrack-nhoff.sh` | post-update | Kernel 6.6: `nf_defrag_ipv6` merkt sich den Next-Header-Offset in einem `u8`; lange Ketten von Erweiterungs-Headern lassen conntrack ein anderes Tupel verbuchen als zugestellt wird, `ct state established` umgehbar (CVE-2026-139281). Linux 48d522b65fb0 als `backport-6.6/690-v7.4-...` | Patch unverändert, nur Zeilennummer; `patch -F0` auf 6.6.159 (OpenWrt 24.10 34fa4b1a), keine OpenWrt-Patches an der Datei. Fix ab 6.6.163, in openwrt-24.10 seit 7591ac62 (16.12.2026); das Skript bricht ab, sobald Gluon dorthin hebt |
| `security/mt76-rx-fixes.sh` | post-update | mt76: zehn Fixe. 950-954 sind RX-Prüfungen: drei von Felix Fietkau (29.11.2026, Cc stable), 025dd5b2 verwirft ein erstes Fragment ohne vollständigen Ethernet-Kopf (Pfad für 802.11s-Mesh), b44e6b26 verwirft auf mt7915/MT7981/MT7986 Rahmen mit hdr_gap hinter den linearen Daten, 5b73860d macht beides im mt7615-Treiber (MT7613/MT7663, MT7629). Dazu fb048281 (Maoyi Xie, 30.11.) mit dem hdr_gap-Fix für mt7603 (MT7628/MT7688) und 27a48eed (Jiale Yao, 25.09.), der in mt76x02 (MT7612/MT7610) die Polsterlängen aus dem Deskriptor gegen die Rahmenlänge prüft. Ohne Fix BUG() oder Schreiben vor `skb->head`. Seit 20.12.2026 außerdem: 955 0cee182b (mt7915: erstes Fragment nur mit Station dahinter), 956 124a0822 (mt7915: Use-after-free beim Entfernen einer Station), 957 7474835f (MT7663: Gruppenverkehr bleibt sonst stehen, wenn die letzte Station im Stromsparmodus geht; u.a. Archer C50 v6, WR902AC v4, Xiaomi 4A 100M intl v2), 958 db325d8a (mt76x02: erster verschlüsselter Rahmen nicht mit PN 0). Seit 21.12.2026: 959 6a2f1454 (A-MSDU-Teile verwerfen, wenn die Station inzwischen abgemeldet ist; Use-after-free im gemeinsamen RX-Pfad, wirkt für mt7915/MT7981/MT7986 und mt7615/MT7613/MT7663, in allen WLANs). Keine CVE; Anlass für 950-954 war die Prüfung zu CVE-2026-79062, die nur den MediaTek-Herstellertreiber trifft | 950-958 unveränderte Cherry-picks, 959 rückportiert (nur Kontext angepasst, geänderte Zeilen wie im Original), als Paketpatches 950-959, `patch -F0` hinter OpenWrts 100-401 auf mt76 eb567bc7 (openwrt-24.10, Quellarchiv per PKG_MIRROR_HASH geprüft), nicht kompiliert. 950-954 in main seit 17.12.2026, 955-958 über mt76 a09ffc45 und 610d5b98. 6a2f1454 in main über mt76 8ff5a5a1, nicht in 24.10/25.12. Das Skript bricht ab, sobald 24.10 mt76 anhebt |
| `security/dnsmasq-fixes.sh` | post-update | dnsmasq 2.93: 36 Sicherheitsfixe (Paketpatches 001-036), darunter CVE-2026-149676 (CVSS 9.2), CVE-2026-133730, Heap-Schreibfehler und die SAD-DNS-Abwehr. dnsmasq-full ist auf jedem Knoten der DNS-Cache der Clients. DNSSEC-, DHCP-, RA- und TFTP-Fixe wirken bei uns nicht, kommen aber mit | Patchsatz aus openwrt-25.12 (ff0eef3370, 17.12.2026), dazu 100 und 200 in der Fassung von 25.12 und PKG_RELEASE 101; 24.10 hat keinen davon (Stand 20.12.2026). `patch -F0` auf dnsmasq-2.93.tar.xz, Host-Build ohne UBus fehlerfrei, kein Gerätetest. Bricht ab, wenn 24.10 dnsmasq anfasst |
| `build/disable-manifest.sh` | pre-update | `disable_manifest()` in image-customization.lua: Images bauen, aber nicht ins Autoupdater-Manifest. Für Geräte, deren Compat-Level mit OpenWrt 24.10 einen Major-Sprung macht (bei uns Linksys E8450 UBI); sysupgrade lehnte das Image sonst stündlich ab | erster Anlass waren die EdgeRouter X, inzwischen migriert |
| `bugfixes/dnsmasq-no-dnssec.sh` | pre-update | dnsmasq-full ohne DNSSEC: spart `libnettle8` und `libgmp10`, rund 460 KB squashfs und damit ebenso viel Overlay auf 8-MB-NOR-Geräten | Gluon schaltet die übrigen dnsmasq-full-Optionen schon ab, DNSSEC nicht |

## Abhängigkeiten

* `gluon-config-mode/wizard-save-lock.sh` setzt `wizard-save-only.sh` voraus.
* `gluon-config-mode/wifi-txpower-save.sh` setzt `outdoor-schalter.sh` voraus (gleiche Datei).
* pre-update-Skripte wirken nur, wenn danach `make update` läuft.
* `lowmem/tunneldigger-watchdog-shell.sh` braucht die
  [community-packages](https://github.com/freifunk-gluon/community-packages)
  als Site-Feed (Paket `ff-mesh-vpn-tunneldigger`), unter beliebigem Namen.
* Die übrigen Skripte sind voneinander unabhängig.

## Entfernt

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
