# WRK_Pocket

Esqueleto inicial em Godot 4.7.2 para o projeto `OPE_PocketGD`. A cena inicial mostra a versão atual e “Powered by Godot”; não inclui conteúdo de jogo.

## Branches e deploy

- `demo`: cada push gera exports Android, Windows, macOS, Linux e Web; a demo Web vai para `/demo/`.
- `main`: cada push incrementa Z sem publicar. O deploy de produção na raiz do GitHub Pages é manual pelo workflow **Build and deploy**.
- O site junta `/` (produção) e `/demo/` (demonstração), mantendo só as branches `main` e `demo`.
- Os builds ficam em **Actions → Build and deploy** por 90 dias.
- Para publicar as páginas, habilite **Settings → Pages → Build and deployment → GitHub Actions** no repositório.

## Versões

Em `demo`, commits `feat:` incrementam Y; outras mudanças incrementam Z. `feat!:` ou `BREAKING CHANGE:` incrementam X. Cada push em `main` incrementa Z. O deploy manual de `main` publica a versão já atualizada.
