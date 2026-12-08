# Ecos do Encantado

Jogo narrativo inspirado no folclore brasileiro, desenvolvido em **Godot 4 com GDScript**.

## Abrir o projeto

1. Instale Godot 4.3 ou superior.
2. Importe esta pasta pelo Project Manager ou abra `project.godot`.
3. Execute o projeto com F6/F5 ou pelo botão de execução.

A cena de entrada é `scenes/boot/boot.tscn`. O fluxo inicial leva ao menu principal e, ao selecionar **Novo Jogo**, inicia a cena de batalha.

## Estrutura

- `assets/art/`: ilustrações, fundos, interfaces e personagens reaproveitados.
- `assets/fonts/`: fontes e licenças.
- `scenes/`: cenas Godot organizadas por fluxo do jogo.
- `scripts/`: lógica em GDScript; `scripts/core/` contém estado e serviços globais.
- `data/`: recursos de jogo editáveis, como personagens, itens, habilidades e diálogos.

## Sistemas iniciais

`GameState` mantém estado de jogador, atributos, inventário, reputação, flags, tempo e combate. `GameManager` controla o ciclo básico do jogo; `SceneManager` centraliza trocas de cena. Os três são autoloads configurados no projeto.

## Cena de batalha

A cena `scenes/battle/battle.tscn` apresenta um confronto 2D em tela de cena, com Aninha e a Cuca como sprites, marcadores e barras de vida, retratos da equipe, seletor de imagem de fundo e cinco habilidades. Clique na arena para caminhar e se esquivar; cada habilidade tem alcance próprio. A Cuca persegue Aninha, prepara ataques que podem ser esquivados, salta para punir cura ou personagens feridos e reage a golpes repetidos com guarda ou recuo. Com metade da vida, entra em uma fase mais agressiva.

O fundo padrão é `bg_boss_forest.jpg`, o sprite de Aninha é `person_aninha.png` e o da Cuca é `enemy_cuca.png`. As imagens de fundo, personagem, companheiro e inimigo também podem ser configuradas nos campos exportados do nó `Battle`. O companheiro começa com um espaço reservado porque ainda não há arte correspondente no projeto.

## Ativos

As imagens e fontes são arquivos fonte de arte e foram mantidas. Arquivos de importação, cenas, prefabs, scripts, plugins e configurações exclusivos do Unity não fazem parte do projeto Godot.
