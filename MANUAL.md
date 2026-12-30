# Manual — Longboard Serra

> Não contém segredos: só diz ONDE ficam.

## Onde fica cada coisa
- `scripts/core/Dados.gd`: serras, modos e novidades. `Save.gd`: o que fica no aparelho. `Som.gd`: som gerado na hora.
- `scripts/core/Updater.gd`: atualização (só releases 1.N deste repositório, com SHA-256). `VetorialId.gd`: entrada (app `longboard`).
- `scripts/pista/`: estrada e cenário. `scripts/jogo/`: física e skatista. `scripts/ui/`: telas.
- `android-extra/`: instalador de atualização do Android. `.github/pc/`: .deb e instalador do Windows.

## Como voltar atrás
- GitHub > Code > Commits > commit culpado > ⋯ > Revert. O número da versão sempre sobe.

## Movimentações importantes
| Data | O que mudou | Onde |
| --- | --- | --- |
| 2026-12-30 | Etapa 1: código dividido, área segura, menu e pausa da suíte, som, Vetorial ID, Atualizar, modo leve, Windows e Linux | projeto inteiro |
| 2026-12-30 | Código da v0.1.0 do Muse recuperado do APK | scripts/main.gd (histórico) |
