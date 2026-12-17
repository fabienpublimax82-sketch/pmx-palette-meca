# Palette méca Publimax
Site (PWA) des couleurs d'usinage TypeEdit, lues dans 83 fichiers .spc (état du 17/12/2026).

Adresse : https://fabienpublimax82-sketch.github.io/pmx-palette-meca/

- `index.html` : le site, une seule page. Nuancier, dossiers, noms des presets, Corel vers méca, points à trancher.
- `manifest.json`, `sw.js`, `palette-*.png` : installation sur l'écran d'accueil et cache hors ligne.
- Quand `index.html` change, changer `VERSION` dans `sw.js`.

Limite : seules les tables de couleurs sont lues, pas les paramètres d'outil ni de profondeur.
