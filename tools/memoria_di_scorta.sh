#!/bin/bash
# 16 GB di memoria di scorta su disco (swap), una volta per macchina: le pipeline compilate dal renderer software sono memoria
# quasi mai riletta, e con la scorta la sala entra. Resta la regola di un solo processo pesante alla volta.
# Uso: bash tools/memoria_di_scorta.sh   (non fa niente se c'è già; serve essere root e avere 20 GB liberi sul disco)
F=/home/user/tools/scorta.swap
[ "$(wc -l < /proc/swaps)" -gt 1 ] && { echo "memoria di scorta già attiva"; exit 0; }
[ "$(df --output=avail -BG "$(dirname "$F")" | tail -1 | tr -dc 0-9)" -lt 20 ] && { echo "disco troppo pieno per la scorta"; exit 1; }
fallocate -l 16G "$F" && chmod 600 "$F" && mkswap "$F" > /dev/null && swapon "$F" && echo "16 GB di scorta attivi"
