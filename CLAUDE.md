# Longboard Serra — notas para quem mexe no código

- Godot 4.3, renderizador Compatibility. `scripts/core/` dados, save, som, atualização e Vetorial ID (autoloads Save, Som, Updater, VetorialId); `scripts/pista/` forma da estrada (Pista) e cenário (Mundo); `scripts/jogo/` física (Corrida) e skatista (Rider); `scripts/ui/` telas (Interface), toque com vários dedos (ControlesToque), tema e ícones; `scripts/Main.gd` junta tudo.
- O código da v0.1.0 do Muse foi recuperado do APK (commit "Recupera a v0.1.0"); a etapa 1 dividiu e corrigiu esse código.
- Testes: `godot --headless --path . -s res://tests/run_tests.gd` (save separado). Mexeu na física? O piloto automático (`Corrida.piloto`) precisa terminar todas as serras sem tombo e vencer o Contra o tempo e o Duelo. O relógio, as medalhas e o rival saem de uma descida limpa desse piloto (`Corrida.tempo_referencia`).
- Pista (etapa 2): traçado por trechos (retas, curvas, zonas de grampos); a estrada sempre desce para -Z, por isso nunca se cruza. Curvatura + é para a direita. `Pista.curvas` lista as curvas fechadas com a velocidade da placa. Guard-rail só do lado do vale e por fora das curvas; sem grade, passar da terra da beira é tombo.
- Relevo: uma grade só para a serra (`Mundo._terreno`), em blocos; até 9 m da estrada fica plano abaixo do asfalto. Fotos da pista: `tools/fotos_pista.gd`.
- Telas: tudo dentro de `Interface.area` (margens seguras do Android); confira com `tools/fotos.gd` em 360x640, 540x1200, 800x1280 e 1280x720.
- Publicação: `.github/workflows/app.yml` testa e, na main, publica a release `1.N` com `LongboardSerra.apk`, `LongboardSerra-Setup.exe` e `longboard-serra.deb`. A chave do APK fica no servidor (`/ci/assinatura`). O servidor (`vetorial-servidor`) serve esses arquivos em `/atualizacao?app=longboard-*` e no Painel Dev.
- Repositório público: nunca coloque chave, token ou senha no código. O jogo nunca guarda a senha do Vetorial ID, só o token.
- Mudança importante: uma linha no topo da tabela do `MANUAL.md`.
