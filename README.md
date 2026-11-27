# hyperframes-storyboard

Un storyboard qu'on touche avant le rendu : chaque plan de ta vidéo HyperFrames devient une rangée de 3 images (début, changement, fin), que tu modifies à la main ou en laissant un commentaire « @Claude » posé sur l'élément.

macOS (les scripts sont en zsh). Tout tourne sur ta machine, sauf les appels à Claude Code (ton compte).

Inspiré du reel d'Ian Tang qui montre un storyboard façon Figma dans Claude Design. Ici, le canevas est ta vraie composition : ce que tu bouges est écrit dans la vidéo.

## Installer en une ligne

- **Donne l'adresse de ce dépôt à Claude Code.** Il lit `CLAUDE.md`, vérifie ce qui manque et te guide.
- **À la main.** `git clone <adresse-de-ce-dépôt> hyperframes-storyboard && cd hyperframes-storyboard && ./install.sh`

### Ce qui reste de ton côté

1. Installer ce qui manque si `./install.sh` affiche `MANQUE` (python 3.9+, ffmpeg, Node avec `npx`, Claude Code).
2. Être connecté·e à Claude Code (`claude` répond dans un terminal).
3. Avoir une composition HyperFrames (un dossier avec `index.html`) à ouvrir.

## Pourquoi

Décrire un mouvement avec des mots marche mal : « un peu plus à gauche », re-rendu, et ça recommence. Ici tu vois chaque plan avant le rendu, tu touches l'élément, et un second agent vérifie que ce que tu as demandé est vraiment fait.

## Comment ça marche

- **Les plans.** Lus dans la composition : un bloc `<script type="application/json" id="plans">[{"t0":0,"t1":3.2,"titre":"Accroche","description":"..."}]</script>` s'il existe, sinon les éléments `[data-plan]` ou `.sec` avec leurs temps, sinon des tranches de 4 s.
- **Les images clés.** `npx hyperframes snapshot` prend 3 images par plan.
- **Retoucher à la main.** Clique une image : elle devient vivante. Déplace, redimensionne, recolore, change un texte. Les gestes vont dans `retouches.json` et sont posés dans `index.html` entre `<!-- retouches:debut -->` et `<!-- retouches:fin -->`. Après avoir reconstruit ta composition : `./storyboard appliquer <dossier>`.
- **Commenter.** Un commentaire posé sur un élément, avec « Envoyer à Claude » coché (c'est le défaut) : `claude -p` (Opus) modifie la composition. La consigne lui demande de ne toucher que ce plan ; ses outils sont limités à lire et écrire des fichiers (plus `python3 <script>` si ta composition est générée par `construire.py` ou `build.py`).
- **Vérifier.** Un second `claude -p` (Sonnet), qui n'a que l'outil de lecture, reçoit les chemins des images avant et après et dit « fait » ou « pas fait ». S'il répond sans avoir ouvert aucun fichier, son verdict est refusé. Pastille rouge, orange, verte.
- **Léger.** Ces appels se lancent sans tes serveurs MCP ni tes réglages perso (`--strict-mcp-config --setting-sources project`) : mesuré sur une machine chargée, un appel passe d'environ 900 000 tokens de contexte à environ 5 000.
- **Fabriquer ce plan.** Rend le plan seul, en mouvement, avec le son.
- **Valider.** Le bouton « Valider le storyboard » refuse tant qu'un commentaire est ouvert ou qu'une retouche ne trouve plus son élément. `./storyboard verifier <dossier>` sort en 0 seulement si le storyboard est validé et que `index.html` n'a pas changé depuis : branche-le devant ton rendu.

## Installer (détail)

Prérequis : python 3.9+, ffmpeg et ffprobe, Node avec `npx` (HyperFrames est appelé en `hyperframes@0.8.140`), Claude Code connecté.

```sh
git clone <adresse-de-ce-dépôt> hyperframes-storyboard && cd hyperframes-storyboard
./install.sh
./storyboard /chemin/vers/ta-composition          # ouvre http://127.0.0.1:8798/ (--port après le dossier)
```

Autres commandes :

```sh
./storyboard appliquer <dossier>   # repose les retouches après une reconstruction
./storyboard controle <dossier>    # refuse si une retouche ne trouve plus son élément
./storyboard verifier <dossier>    # 0 = validé et inchangé
```

## Configuration

Aucune. Le port se change avec `--port`. Tout l'état vit à côté de ta composition : `retouches.json` et un dossier `storyboard/` (images, journal, validation).

## Vie privée et limites

- **Où vivent tes données :** dans le dossier de ta composition, sur ta machine.
- **Ce qui sort de ta machine :** quand un commentaire part (« Envoyer à Claude » est coché par défaut) : ton commentaire, le code de ta composition (`index.html` ou le script qui la génère) et les images du plan, envoyés à Claude par Claude Code sur ton compte. Rien ne part pour une retouche faite à la main. `npx` télécharge HyperFrames depuis npm au premier lancement. Le serveur écoute seulement sur 127.0.0.1.
- **Identifiants :** aucun dans ce dépôt. Claude Code utilise sa propre connexion ; la variable `ANTHROPIC_API_KEY` est retirée des appels pour ne pas facturer une clé API en silence.
- **Ce que ça ne fait pas :** pas de courbes d'animation par élément ; ne marche qu'avec des compositions HyperFrames verticales 1080x1920 ; les onglets Calques et Code sont encore jeunes.
- **Le son de « Fabriquer ce plan » :** si la composition coupe tout son, l'outil cherche dans le dossier parent un fichier audio ou vidéo de même durée (`*.reel.mp4`, `*.mp4`, `*.wav`) et s'en sert pour la voix.
- **Support :** au mieux, sans garantie (voir LICENSE).

## Développement

```sh
tests/test-storyboard.sh
```

## Licence

MIT, voir [LICENSE](LICENSE).
