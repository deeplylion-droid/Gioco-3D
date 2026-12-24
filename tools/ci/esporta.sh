#!/usr/bin/env bash
# Esporta un pacchetto del gioco, lo controlla e mette in build/release/ il file per la Release.
# Uso: tools/ci/esporta.sh windows|linux|windows_unico <versione>
set -euo pipefail
cd "$(dirname "$0")/../.."
V="$2"
mkdir -p "build/$1" build/release
case "$1" in
  windows)
    godot --headless --path godot --export-release "Windows Desktop" ../build/windows/JillyJubilee.exe
    test -f build/windows/JillyJubilee.exe -a -f build/windows/JillyJubilee.pck
    # Pacchetti: i doppioni tolti da EsportaSenzaDoppioni rimandano a dati che ci sono; peso per cartella.
    python3 tools/verifica_pck.py build/windows/JillyJubilee.pck 20
    ;;
  linux)
    godot --headless --path godot --export-release "Linux" ../build/linux/JillyJubilee.x86_64
    test -f build/linux/JillyJubilee.x86_64 -a -f build/linux/JillyJubilee.pck
    python3 tools/verifica_pck.py build/linux/JillyJubilee.pck 0
    ;;
  windows_unico)
    # Windows in un solo file: il .pck è dentro l'eseguibile (si avvia con un doppio clic, senza scompattare).
    godot --headless --path godot --export-release "Windows Portatile" ../build/windows_unico/JillyJubilee.exe
    test "$(stat -c %s build/windows_unico/JillyJubilee.exe)" -gt 100000000
    python3 tools/verifica_pck.py build/windows_unico/JillyJubilee.exe 0
    # GitHub non accetta file di Release sopra i 2 GiB: l'exe unico si pubblica solo sotto 1,95 GB,
    # altrimenti resta solo lo zip (docs/tecnico/peso_build.md: cosa si può alleggerire).
    LIMITE_EXE=1950000000
    PESO_EXE=$(stat -c %s build/windows_unico/JillyJubilee.exe)
    if [ "$PESO_EXE" -lt "$LIMITE_EXE" ]; then
      mv build/windows_unico/JillyJubilee.exe "build/release/JillyJubilee-windows-v$V.exe"
      echo "Exe unico: $((PESO_EXE / 1000000)) MB (pubblicato su main; limite $((LIMITE_EXE / 1000000)) MB)"
    else
      echo "::warning title=Exe unico non pubblicato::L'exe unico pesa $((PESO_EXE / 1000000)) MB, sopra il limite di $((LIMITE_EXE / 1000000)) MB: nella Release c'è solo lo zip di Windows. Vedi docs/tecnico/peso_build.md per alleggerire il pacchetto."
    fi
    ;;
  *) echo "pacchetto sconosciuto: $1"; exit 2 ;;
esac
if [ "$1" != windows_unico ]; then
  # anche fuori da main: uno zip troppo grande si deve sapere prima dell'unione
  Z="JillyJubilee-$1-v$V.zip"
  (cd "build/$1" && zip -9 -q "../release/$Z" JillyJubilee.*)
  if [ "$(stat -c %s "build/release/$Z")" -ge 2147483648 ]; then
    echo "::error title=Zip troppo grande::$Z supera i 2 GiB, GitHub non lo accetta nella Release. Vedi docs/tecnico/peso_build.md."
    exit 1
  fi
fi
ls -la build/release "build/$1"
df -h / | tail -1
