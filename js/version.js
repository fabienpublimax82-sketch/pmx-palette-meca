/* pmx-palette-meca · version.js — LE SEUL endroit où changer la version.
   Lu par la page (fenêtre ⓘ, journal) ET par le service worker (sw.js) :
   changer ce numéro déclenche la mise à jour de l'appli installée. */
var PMX_VERSION = 'p30';
var PMX_JOURNAL = [
  { v: 'p30', date: '18/12/2026', texte: 'Palette méca renommée Méca numérique.' },
  { v: 'p29', date: '18/12/2026', texte: 'Barre simplifiée : Nuancier, Fraises, Scripts, Essais, Commandes, Réglages.' },
  { v: 'p28', date: '18/12/2026', texte: 'Menu Réglages : Recommandation, Export, Noms des presets et Corel vers méca y sont rangés.' },
  { v: 'p27', date: '18/12/2026', texte: 'Nouvel onglet Essais : journal des essais d\u2019usinage (matière, fraise, réglages, ✓ ou ✗).' },
  { v: 'p26', date: '18/12/2026', texte: 'Nouvel onglet Fraises : catalogue DIXI S.43/2026 avec favoris.' },
  { v: 'p25', date: '18/12/2026', texte: 'Commandes : historique des tests et résultats bruts archivés.' },
  { v: 'p24', date: '18/12/2026', texte: 'Perçage V3 et Doublons lisent maintenant la couleur réelle des objets.' },
  { v: 'p24', date: '18/12/2026', texte: 'Nouvel onglet Commandes : la notice de toutes les commandes TypeEdit trouvées.' },
  { v: 'p22', date: '18/12/2026', texte: 'Scripts : COULEURS_OBJETS (lit et etiquette la couleur de chaque objet).' },
  { v: 'p21', date: '18/12/2026', texte: 'Scripts : SONDE_COULEUR4 (lecture des couleurs par le presse-papiers, EMF).' },
  { v: 'p20', date: '18/12/2026', texte: 'Scripts : SONDE_COULEUR3 (propriétés graphiques, export, presse-papiers).' },
  { v: 'p19', date: '18/12/2026', texte: 'Scripts : ETIQUETTES_TEST (couleur marquee par etiquette).' },
  { v: 'p18', date: '18/12/2026', texte: 'Scripts : SONDE_COULEUR2 (parent des objets, etiquettes).' },
  { v: 'p17', date: '18/12/2026', texte: 'SONDE_COULEUR : Dim dans les boucles deplaces.' },
  { v: 'p16', date: '18/12/2026', texte: 'SONDE_COULEUR corrigee : mot reserve resume renomme.' },
  { v: 'p15', date: '18/12/2026', texte: 'Scripts : SONDE_COULEUR pour trouver comment lire la couleur d2019un objet.' },
  { v: 'p14', date: '17/12/2026', texte: 'Scripts : DECOUVERTE_COMMANDES (lecture seule) pour répertorier les commandes de TypeEdit.' },
  { v: 'p13', date: '17/12/2026', texte: 'Scripts : icône Import EPS couleur ajoutée.' },
  { v: 'p12', date: '17/12/2026', texte: 'Scripts : sondes et anciennes versions retirées.' },
  { v: 'p11', date: '17/12/2026', texte: 'Onglet Scripts : tous les scripts TypeEdit et les icônes, en téléchargement et copie.' },
  { v: 'p10', date: '17/12/2026', texte: 'Archive : feuilles modifiables (textes, couleurs, cases), couleurs des presets et des dossiers ajoutées.' },
  { v: 'p9', date: '17/12/2026', texte: 'Archive : les 3 feuilles refaites en numérique, même trame.' },
  { v: 'p8', date: '17/12/2026', texte: 'Archive : feuille des presets mise au propre.' },
  { v: 'p7', date: '17/12/2026', texte: 'Onglet Archive : photos des feuilles, palette imprimable avec annotations manuscrites.' },
  { v: 'p6', date: '17/12/2026', texte: 'Onglet Recommandation : action proposée pour chaque couleur, cinq couleurs à créer, application et annulation en un clic.' },
  { v: 'p5', date: '17/12/2026', texte: 'Nom, matière, épaisseur et usinage pré-remplis à partir du nom existant de la couleur.' },
  { v: 'p4', date: '17/12/2026', texte: 'Mode édition (nom, matière, épaisseur, usinage, à supprimer), export du tableau (CSV) et de la palette Corel (XML), sauvegarde des modifications.' },
  { v: 'p3', date: '17/12/2026', texte: 'Une section par onglet. Menu ⓘ (installer, version, partager, QR code) et bouton ⟳ Actualiser, comme le hub.' },
  { v: 'p2', date: '17/12/2026', texte: 'Charte des applis Publimax (atelier), splash, logo.' },
  { v: 'p1', date: '17/12/2026', texte: 'Première version installable : nuancier, dossiers, presets, Corel vers méca, à trancher.' }
];
