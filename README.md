# ATTACK ZONE — Fighting Game (LÖVE 11.x)

## Como rodar
1. Instale o [LÖVE 11.4+](https://love2d.org).
2. Arraste esta pasta (ou o arquivo `AttackZone.love`) para cima do `love.exe`, ou rode `love .` dentro da pasta.

## Modos
- **Jogar vs CPU** — melhor de 3 (configurável), 3 dificuldades.
- **Versus 2 Jogadores** — no mesmo teclado.
- **Treino** — boneco parado, sem tempo.

## Cenários
Depois de escolher os lutadores, você escolhe o mapa (ou **Aleatório**). O último escolhido fica salvo.

| Mapa | Descrição |
|---|---|
| Arena das Chamas | Coliseu em brasa (procedural, com chamas e brasas) |
| Santuário em Ruínas | Runas azuis, relâmpagos e pétalas ao luar |
| Floresta Antiga | Raízes milenares, feixes de luz e vaga-lumes |

Os mapas com imagem têm parallax leve (o fundo acompanha os lutadores), partículas de ambiente e um chão
escurecido sob os pés. Para adicionar um mapa: coloque a imagem 16:9 em `assets/stages/` e acrescente uma
entrada em `src/data/stages.lua` (`floorY` alinha o chão da imagem com os pés dos lutadores).

## Controles
| Ação | Solo (vs CPU / Treino) | Versus P1 | Versus P2 |
|---|---|---|---|
| Mover | A/D ou ←/→ | A/D | ←/→ |
| Pular | W ou ↑ | W | ↑ |
| Bloquear | S ou ↓ | S | ↓ |
| Correr (segurar) | Shift | L-Shift | R-Shift |
| Soco | J / Z / F | F | , (ou Num 1) |
| Chute | L / C / G | G | . (ou Num 2) |
| Especial | K / X / H | H | / (ou Num 3) |

Geral: `ESC`/`P` pausa · `R` reinicia a luta · `F11` tela cheia.

**Combos:** depois de acertar um soco, cancele para chute ou especial; depois do chute, cancele para o especial.

## Personagens
| Lutador | Estilo | Especial |
|---|---|---|
| REDDEATH | Forte e resistente | Bola de Fogo |
| RAZER | Rápido, frágil, garras | Lâmina Sombria (rápida) |
| TAKYON | Alcance longo (lâminas) | Corte Relâmpago (lento, forte) |
| OCEAN KING | Ágil, lanças rasteiras | Lança de Gelo (lança o inimigo; pule para desviar) |

## Sprites animados
Em batalha, os quatro lutadores usam quadros de sprites (parado, andar, correr, pular/cair, bloqueio, dano,
KO, soco, chute e especial; RedDeath, Takyon e Ocean King também têm o sprite do projétil). O **Razer** tem
um quadro por pose (andar, correr e parado têm 1 quadro cada), então a engine soma balanço, inclinação e
respiração procedurais sobre esses quadros; o projétil dele é o efeito procedural "Lâmina Sombria".
As telas de menu, seleção e customização continuam usando as ilustrações.

O jogo carrega os atlas prontos de `assets/characters/<id>_atlas.png` + `.lua`. Para refazê-los ou trocar a arte:
1. Coloque a folha em `tools/sheets/` e registre os quadros em `tools/specs.py`
   (`("c", n)` = quadro n detectado, `("s", n, partes, k)` = divide um bloco, `("r", (x0,y0,x1,y1))` = região manual).
   Folhas com fundo branco (como as do Razer) usam `mode="white"` e quadros no formato `("folha", n)`.
2. Rode `python3 tools/build_atlas.py` (precisa de Python 3, Pillow, NumPy e SciPy).
3. No `roster.lua`, aponte `sprite.atlas` para o `.lua` gerado.

Animações usadas pela engine: `idle walk run jump fall block blockhit hurt ko win punch kick special`
(todas opcionais, menos `idle`) e `projectile`. Se faltar alguma, o jogo cai para o `idle`.

## Estrutura
```
main.lua / conf.lua
assets/stages/       imagens dos cenários
assets/characters/   arte estática (retratos) + atlas de animação (*_atlas.png/.lua)
tools/               gerador de atlas a partir das folhas de sprites (opcional, só para desenvolvimento)
src/core/            config, util, entrada, áudio procedural, cenas, câmera, opções salvas
src/data/roster.lua  elenco: stats, cores, especial, sprite
src/data/stages.lua  cenários (imagem, chão, ambiente)
src/game/            fighter (lógica) · fighter_view (visual) · world · controllers (jogador/CPU) · stage · partículas · projéteis
src/ui/              widgets (menus) e HUD
src/scenes/          menu · seleção · seletor de mapas · luta · opções · customização
```

## Adicionar um personagem
1. Coloque o PNG (fundo transparente, recortado rente ao corpo) em `assets/characters/`. Para animar, gere também um atlas (seção acima).
2. Copie uma entrada em `src/data/roster.lua` e ajuste `id`, `stats`, `special`, `sprite.height`, `sprite.pivotX`
   (centro do corpo, 0–1), `sprite.facesRight` e `sprite.portrait` (recorte do rosto, em frações da imagem).
3. Pronto: aparece na seleção, na customização e no menu. Sem PNG, o jogo usa uma silhueta de reserva.

## Balanceamento
Tudo em `src/core/config.lua` (física, tempos), `src/game/moves.lua` (golpes) e `src/data/roster.lua` (stats).

As opções e cores personalizadas ficam salvas automaticamente (`settings.lua` na pasta de saves do LÖVE).
