import json
codice = open('cella.py', encoding='utf-8').read().rstrip('\n')
testo = """# Jilly Jubilee nel tuo Google Drive

Mette l'ultima versione del gioco, l'exe per Windows, nel tuo Google Drive. Non passa dal telefono e non consuma i tuoi giga: fanno tutto i computer di Google.

1. Premi il **triangolo** qui sotto.
2. Google chiede il permesso di usare il tuo Drive: scegli il tuo account e accetta.
3. Lascia la pagina aperta finché compare **FATTO**.

Servono circa 2 GB liberi. Vale anche per le versioni prossime: prende sempre l'ultima."""
righe = lambda s: [r + '\n' for r in s.split('\n')[:-1]] + [s.split('\n')[-1]]
nb = {"nbformat": 4, "nbformat_minor": 0,
      "metadata": {"colab": {"name": "Metti Jilly Jubilee nel mio Drive.ipynb", "provenance": []},
                   "kernelspec": {"name": "python3", "display_name": "Python 3"}, "language_info": {"name": "python"}},
      "cells": [{"cell_type": "markdown", "metadata": {"id": "spiegazione"}, "source": righe(testo)},
                {"cell_type": "code", "metadata": {"id": "exe_nel_drive", "cellView": "form"}, "source": righe(codice), "execution_count": None, "outputs": []}]}
open('drive.ipynb', 'w', encoding='utf-8').write(json.dumps(nb, ensure_ascii=False, indent=1))
print(len(json.dumps(nb, ensure_ascii=False)))
