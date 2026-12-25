#!/usr/bin/env bash
# Tiene d'occhio un processo Godot mio e lo ferma prima che finisca la memoria della macchina.
# Uso: guardia_memoria.sh <pid> <limite in MB di memoria libera> <file di traccia>
while kill -0 "$1" 2>/dev/null; do
  L=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo); R=$(awk '/VmRSS/{print int($2/1024)}' /proc/"$1"/status 2>/dev/null)
  echo "$(date -u +%T) rss ${R:-0} libera $L" >> "$3"
  if [ "$L" -lt "$2" ]; then echo "FERMATO: memoria libera $L MB" >> "$3"; kill "$1"; break; fi
  sleep 3
done
