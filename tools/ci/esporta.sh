#!/usr/bin/env bash
# Esporta un pacchetto del gioco, lo controlla e mette in build/release/ il file per la Release.
# Uso: tools/ci/esporta.sh windows|linux|windows_unico <versione>
set -euo pipefail
cd "$(dirname "$0")/../.."
V="$2"
mkdir -p "build/$1" build/release
# Col renderer acceso (quello software basta, anche per Windows): solo così Godot cuoce gli shader nel pacchetto
# (shader_baker nei preset). Con --headless non li cuoce e non lo dice: il primo avvio li compilava tutti sul momento.
if ! command -v xvfb-run > /dev/null || ! ls /usr/share/vulkan/icd.d/lvp_icd*.json > /dev/null 2>&1; then
  sudo apt-get update -qq
  sudo apt-get install -y -qq mesa-vulkan-drivers xvfb > /dev/null
fi
esporta() {
  # (le scene già convertite da un'esportazione di prima non passano più dalla cottura: 16 shader invece di 158)
  rm -rf godot/.godot/exported
  xvfb-run -a -s "-screen 0 320x180x24" godot --path godot --rendering-driver vulkan --export-release "$@" 2>&1 | tee build/esporta.log
  local cotti; cotti=$(grep -c "vulkan.cache" build/esporta.log || true)
  echo "shader cotti nel pacchetto: $cotti"
  # (la 0.8.2 ne cuoceva 158 con 263 file di shader; da quando il gioco è tornato alla base della 0.6.1 i file sono 67. Senza cottura
  # sono 0, e 16 se restano le scene già convertite)
  if [ "$cotti" -lt 40 ]; then echo "::error::l'esportazione non ha cotto gli shader"; return 1; fi
}
case "$1" in
  windows)
    esporta "Windows Desktop" ../build/windows/JillyJubilee.exe
    test -f build/windows/JillyJubilee.exe -a -f build/windows/JillyJubilee.pck
    # Pacchetti: i doppioni tolti da EsportaSenzaDoppioni rimandano a dati che ci sono; peso per cartella.
    python3 tools/verifica_pck.py build/windows/JillyJubilee.pck 20
    ;;
  linux)
    esporta "Linux" ../build/linux/JillyJubilee.x86_64
    test -f build/linux/JillyJubilee.x86_64 -a -f build/linux/JillyJubilee.pck
    python3 tools/verifica_pck.py build/linux/JillyJubilee.pck 0
    ;;
  windows_unico)
    # Windows in un solo file: il .pck è dentro l'eseguibile (si avvia con un doppio clic, senza scompattare).
    esporta "Windows Portatile" ../build/windows_unico/JillyJubilee.exe
    test "$(stat -c %s build/windows_unico/JillyJubilee.exe)" -gt 100000000
    python3 tools/verifica_pck.py build/windows_unico/JillyJubilee.exe 0
    # GitHub non accetta file di Release sopra i 2 GiB (2147 MB): l'exe unico si pubblica solo sotto 2140 MB,
    # altrimenti resta solo lo zip (docs/tecnico/peso_build.md: cosa si può alleggerire).
    LIMITE_EXE=2140000000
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
  # (la compressione piena, due minuti e mezzo, solo dove nasce la Release; quella veloce pesa di più: il controllo è prudente)
  LIVELLO=1; [ "${GITHUB_REF:-}" = refs/heads/main ] && LIVELLO=9
  Z="JillyJubilee-$1-v$V.zip"
  (cd "build/$1" && zip "-$LIVELLO" -q "../release/$Z" JillyJubilee.*)
  if [ "$(stat -c %s "build/release/$Z")" -ge 2147483648 ]; then
    echo "::error title=Zip troppo grande::$Z supera i 2 GiB, GitHub non lo accetta nella Release. Vedi docs/tecnico/peso_build.md."
    exit 1
  fi
fi
ls -la build/release "build/$1"
df -h / | tail -1
