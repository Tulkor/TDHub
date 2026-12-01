#!/usr/bin/env bash
# Automatische Testläufe: Bots spielen ganze Partien (tools/testlauf/), mehrere parallel.
# Aufruf: tools/testlauf.sh <modus|alle> [--stufen=1,2,3,4] [--seeds=1,2,3] [--schwierigkeiten=einfach,mittel,schwer]
#   [--aufstiege=0,5] [--jobs=3] [--tempo=4] [--extra="--rasse=punks"] [--aus=datei.jsonl] [--label=vorher]
#   [--skills=20,50,80] stufenlose Spielstärke 0–100 statt --stufen (beste Stufe mit Fehlern, bot_basis.wurf)
#   [--szenario=standard] feste Szenarien aus tools/testlauf/szenarien.json (schnell, standard, schwierigkeit);
#     Modus darf dann fehlen, weitere Argumente überschreiben das Szenario.
#   Checkpoints: --extra="--cp_welle=20 --cp_datei=/tmp/cp.stand" legt einen Stand ab, --extra="--checkpoint=/tmp/cp.stand" startet daraus.
# Modi: gemtd eevetd shoppingmaul randgruppen youtd survivors bollwerk (Bollwerk: --extra="--held=zix"). Standard: nur Mittel ohne Aufstieg. Aufstieg gilt nur auf Schwer.
# Jede Zeile enthält Revision, Daten-/Code-/Bot-Fingerabdruck und ende (sieg|niederlage|zeitlimit|abbruch); auch Läufe
# ohne Ergebnis werden als abbruch geschrieben. Logs unter /tmp/gemtd-testlauf/, Ergebnisse in /tmp/gemtd-testlauf/ergebnisse.jsonl.
# Auswertung: python3 tools/testlauf/auswerten.py [ergebnisse.jsonl] [--md=bericht.md]
# Vorher/nachher: python3 tools/testlauf/vergleich.py vorher.jsonl nachher.jsonl [--md=…] (Ablauf in docs/claude/werkzeuge.md)
set -uo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH"
GODOT="${GODOT:-godot}"
MODUS=""
[ $# -gt 0 ] && [ "${1#--}" = "$1" ] && { MODUS="$1"; shift; }
STUFEN="1,2,3,4"; SEEDS="1,2,3"; JOBS=3; TEMPO=4; EXTRA=""; DIFFS="mittel"; ASCS="0"
OUT=/tmp/gemtd-testlauf; AUS="$OUT/ergebnisse.jsonl"; SK=stufe; LABEL=""; SZENARIO=""; MODI=""
ARGS=("$@")
for a in "$@"; do [ "${a%%=*}" = --szenario ] && SZENARIO="${a#*=}"; done
if [ -n "$SZENARIO" ]; then
	mapfile -t SZ < <(python3 tools/testlauf/protokoll.py szenario "$SZENARIO" | tr -d '\r') || exit 1
	[ ${#SZ[@]} -eq 0 ] && exit 1
	ARGS=("${SZ[@]}" "$@")
fi
for a in "${ARGS[@]}"; do
	case "$a" in
		--stufen=*) STUFEN="${a#*=}"; SK=stufe ;;
		--skills=*) STUFEN="${a#*=}"; SK=skill ;;
		--seeds=*) SEEDS="${a#*=}" ;;
		--jobs=*) JOBS="${a#*=}" ;;
		--tempo=*) TEMPO="${a#*=}" ;;
		--extra=*) EXTRA="${a#*=}" ;;
		--schwierigkeiten=*) DIFFS="${a#*=}" ;;
		--aufstiege=*) ASCS="${a#*=}" ;;
		--aus=*) AUS="${a#*=}" ;;
		--label=*) LABEL="${a#*=}" ;;
		--modi=*) MODI="${a#*=}" ;;
	esac
done
[ -z "$MODUS" ] && MODUS="$MODI"
[ -z "$MODUS" ] && { sed -n 2,15p "$0"; exit 1; }
MODUS="${MODUS//,/ }"
[ "$MODUS" = alle ] && MODUS="gemtd eevetd shoppingmaul randgruppen youtd survivors bollwerk"
mkdir -p "$OUT"
tools/godot_import.sh >/dev/null 2>&1
META=$(python3 tools/testlauf/protokoll.py meta | tr -d '\r')
echo "Stand: $META"
lauf() {
	local m=$1 s=$2 sd=$3 df=$4 as=$5 tag="$1_${SK:0:2}$2_$3_$4_$5${EXTRA:+_$(echo "$EXTRA" | tr -cd 'a-z0-9')}${LABEL:+_$LABEL}"
	timeout 5400 "$GODOT" --headless --audio-driver Dummy --fixed-fps 60 --path . res://tools/testlauf/testlauf.tscn -- \
		--modus="$m" --$SK="$s" --seed="$sd" --tempo="$TEMPO" --schwierigkeit="$df" --aufstieg="$as" $EXTRA \
		> "$OUT/$tag.log" 2>&1
	local code=$?
	local p; p=$(printf '{"modus":"%s","art":"%s","wert":"%s","seed":"%s","schwierigkeit":"%s","aufstieg":"%s","tempo":"%s","label":"%s","szenario":"%s","extra":"%s"}' \
		"$m" "$SK" "$s" "$sd" "$df" "$as" "$TEMPO" "$LABEL" "$SZENARIO" "${EXTRA//\"/}")
	python3 tools/testlauf/protokoll.py zeile "$OUT/$tag.log" "$code" "$META" "$p" "$AUS"
}
export -f lauf; export OUT TEMPO EXTRA AUS SK GODOT META LABEL SZENARIO
# Kombinationen: Aufstieg > 0 nur auf Schwer (wie im Startfenster), sonst doppelte Läufe
for m in $MODUS; do for df in ${DIFFS//,/ }; do for as in ${ASCS//,/ }; do
	[ "$as" != 0 ] && [ "$df" != schwer ] && [ "$df" != 2 ] && continue
	for s in ${STUFEN//,/ }; do for sd in ${SEEDS//,/ }; do echo "$m $s $sd $df $as"; done; done
done; done; done | xargs -P "$JOBS" -L1 bash -c 'lauf $0 $1 $2 $3 $4'
