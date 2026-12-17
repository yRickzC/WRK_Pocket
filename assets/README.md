# Assets do jogo

```text
assets/
├── textures/
│   ├── tiles/
│   │   ├── terrain/
│   │   ├── structures/
│   │   └── decorations/
│   ├── items/
│   ├── player/
│   ├── npcs/
│   ├── creatures/
│   ├── effects/
│   └── ui/
├── audio/
│   ├── music/
│   ├── sfx/
│   └── ambience/
└── resources/
    ├── tilesets/
    └── sprite_frames/
```

- **Tiles** — salve um PNG por tile, preservando o tamanho da célula e a transparência. Use caminhos como `textures/tiles/terrain/grass_01.png`.
- **Sprites** — salve um PNG por item ou por frame de animação. Agrupe os frames em uma subpasta com o nome do personagem, como em `textures/npcs/merchant/walk_down_01.png`.
- **Áudio** — separe trilhas em `music/`, efeitos sonoros em `sfx/` e sons de ambiente em `ambience/`.
- **Recursos do Godot** — guarde os arquivos `.tres` de `TileSet` e `SpriteFrames` nas respectivas pastas.

Ao importar um pacote de terceiros, registre a fonte, a autoria e a licença junto aos arquivos.
