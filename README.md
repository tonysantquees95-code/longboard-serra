# Longboard Serra

Downhill de longboard nas serras brasileiras, da Vetorial Tech. Godot 4.3 (Compatibility), Android, Windows e Linux.

Serras: Graciosa (PR), Rio do Rastro (SC), Corvo Branco (SC), Serra do Mar (SP) e Estrada Real (MG).
Modos: Contra o tempo, Duelo, Carreira, Treino e Estrada infinita.

Como descer: a placa antes de cada curva fechada mostra a velocidade. Chegou rápido demais, as rodas escapam: freie antes ou faça o slide (freio + direção). Bater forte na grade, passar da terra onde não há grade ou perder a aderência dá tombo; você levanta um pouco antes de onde caiu.

## Rodar no Linux
    godot --path . --import      # só na primeira vez
    godot --path .               # joga (setas, ↑ tuck, ↓ freio, espaço remar, Esc pausa)
    godot --headless --path . -s res://tests/run_tests.gd

## Fotos e desempenho (precisa de tela; no servidor use xvfb-run)
    godot --path . --resolution 540x1200 -s res://tools/fotos.gd -- /tmp/fotos celular barras
    godot --path . -s res://tools/desempenho.gd -- leve

A pasta `tools/` não vai para o APK.
