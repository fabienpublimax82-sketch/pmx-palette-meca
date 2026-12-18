# Méca numérique Publimax
Site (PWA) des couleurs d'usinage TypeEdit, lues dans 83 fichiers .spc (état du 17/12/2026).

Adresse : https://fabienpublimax82-sketch.github.io/pmx-palette-meca/

- `index.html` : le site, une seule page. Nuancier modifiable, recommandation, archive, export (CSV et palette Corel), dossiers, noms des presets, Corel vers méca, points à trancher.
- `css/style.css` : charte commune des applis Publimax (atelier r4) + mode sombre. `img/` : logos et photo du splash.
- `manifest.json`, `sw.js`, `palette-*.png` : installation sur l'écran d'accueil et cache hors ligne.
- Quand `index.html` change, changer `PMX_VERSION` dans `js/version.js` (et les `?v=` dans index.html). Version actuelle : dans `js/version.js` (p30).

Limite : seules les tables de couleurs sont lues, pas les paramètres d'outil ni de profondeur.
