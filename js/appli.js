/* =====================================================================
   pmx-palette-meca · appli.js — fenêtre « Appli » (reprise du hub) : installer,
   version, mise à jour, partager, QR code, vider le cache, aide désinstallation.
   Indépendant des écrans : s'ouvre par tout élément [data-appli].
   ===================================================================== */
(function () {
  'use strict';

  var VERSION = window.PMX_VERSION || '?';
  var JOURNAL = window.PMX_JOURNAL || [];
  // Le domaine github.io est partagé avec le hub, Stock, Teintes… : on ne touche qu'aux caches pmx-palette-.
  // Les annotations (pm-notes, pm-done) ne sont JAMAIS effacées par cette fenêtre.

  var invite = null;          // évènement d'installation mis de côté (Android / PC)
  var swEnAttente = null;     // nouveau service worker prêt
  var versionEnLigne = null;  // version lue sur le serveur

  function esc(s) {
    return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }
  function lienApp() { return location.origin + location.pathname.replace(/[^/]*$/, ''); }

  /* ---------- détection de l'appareil ---------- */
  var ua = navigator.userAgent;
  var estIOS = /iPhone|iPad|iPod/.test(ua) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
  var estAndroid = /Android/.test(ua);
  function estInstallee() {
    return window.matchMedia('(display-mode: standalone)').matches || window.navigator.standalone === true;
  }

  /* ---------- service worker ---------- */
  if ('serviceWorker' in navigator) {
    window.addEventListener('load', function () {
      navigator.serviceWorker.register('sw.js').then(function (reg) {
        if (reg.waiting && navigator.serviceWorker.controller) { swEnAttente = reg.waiting; signalerMaj(); }
        reg.addEventListener('updatefound', function () {
          var nouveau = reg.installing;
          nouveau.addEventListener('statechange', function () {
            if (nouveau.state === 'installed' && navigator.serviceWorker.controller) { swEnAttente = nouveau; signalerMaj(); }
          });
        });
      }).catch(function () { /* pas de service worker : la palette marche quand même, en ligne */ });
      var recharge = false;
      navigator.serviceWorker.addEventListener('controllerchange', function () {
        if (recharge) return; recharge = true; location.reload();
      });
    });
  }
  window.addEventListener('beforeinstallprompt', function (e) { e.preventDefault(); invite = e; rafraichir(); });
  window.addEventListener('appinstalled', function () { invite = null; rafraichir(); });

  function signalerMaj() {
    document.documentElement.classList.add('maj-dispo');
    rafraichir();
  }

  // Compare la version chargée avec celle en ligne (sans passer par le cache)
  function verifierVersion() {
    return fetch('js/version.js?t=' + Date.now(), { cache: 'no-store' }).then(function (r) { return r.text(); })
      .then(function (t) {
        var m = t.match(/PMX_VERSION\s*=\s*'([^']+)'/);
        versionEnLigne = m ? m[1] : null;
        if (versionEnLigne && versionEnLigne !== VERSION) signalerMaj();
        return versionEnLigne;
      }).catch(function () { versionEnLigne = null; return null; });
  }

  function mettreAJour() {
    if (swEnAttente) { swEnAttente.postMessage('ACTIVER'); return; }
    // pas de service worker en attente : on force une mise à jour puis on recharge
    if (navigator.serviceWorker && navigator.serviceWorker.getRegistration) {
      navigator.serviceWorker.getRegistration().then(function (reg) {
        return reg ? reg.update() : null;
      }).then(function () { location.reload(); }, function () { location.reload(); });
    } else location.reload();
  }

  /* ---------- QR code (généré ici, aucun service extérieur) ---------- */
  function qrSvg(texte) {
    var qr = window.qrcode(0, 'M');
    qr.addData(texte); qr.make();
    return qr.createSvgTag({ cellSize: 6, margin: 2, scalable: true });
  }
  function qrPng(texte) {
    var qr = window.qrcode(0, 'M');
    qr.addData(texte); qr.make();
    var n = qr.getModuleCount(), cell = 12, marge = 4 * cell, taille = n * cell + 2 * marge;
    var c = document.createElement('canvas'); c.width = c.height = taille;
    var g = c.getContext('2d'); g.fillStyle = '#fff'; g.fillRect(0, 0, taille, taille); g.fillStyle = '#000';
    for (var y = 0; y < n; y++) for (var x = 0; x < n; x++) if (qr.isDark(y, x)) g.fillRect(marge + x * cell, marge + y * cell, cell, cell);
    return c.toDataURL('image/png');
  }

  /* ---------- contenu de la fenêtre ---------- */
  function blocInstaller() {
    if (estInstallee()) return '<p class="ok">✓ L\'appli est installée sur cet appareil.</p>';
    if (invite) return '<button class="bouton" data-act="installer">Installer l\'appli</button>';
    if (estIOS) return '<ol class="etapes-aide"><li>Ouvre ce lien dans <strong>Safari</strong>.</li>' +
      '<li>Touche <strong>Partager</strong> (le carré avec la flèche vers le haut).</li>' +
      '<li>Choisis <strong>« Sur l\'écran d\'accueil »</strong>, puis <strong>Ajouter</strong>.</li></ol>';
    if (estAndroid) return '<p>Ouvre le menu <strong>⋮</strong> de Chrome, puis <strong>« Installer l\'application »</strong> ou <strong>« Ajouter à l\'écran d\'accueil »</strong>.</p>';
    return '<p>Dans Chrome ou Edge, clique sur l\'icône <strong>Installer</strong> à droite de la barre d\'adresse (ou menu ⋮ › « Installer Méca numérique »).</p>';
  }
  function blocDesinstaller() {
    if (estIOS) return 'Appui long sur l\'icône Palette › <strong>Supprimer l\'app</strong>.';
    if (estAndroid) return 'Appui long sur l\'icône Palette › <strong>Désinstaller</strong> (ou glisser vers « Désinstaller »).';
    return 'Ouvre l\'appli installée, menu <strong>⋮</strong> en haut à droite › <strong>Désinstaller Méca numérique</strong>. Ou dans Chrome : <code>chrome://apps</code>, clic droit › Supprimer.';
  }

  function contenu() {
    var maj = versionEnLigne && versionEnLigne !== VERSION;
    return '<div class="appli-entete"><img src="palette-192.png" alt=""><div><strong>Méca numérique</strong>' +
      '<span>Version ' + esc(VERSION) + (maj ? ' · <b class="attente">' + esc(versionEnLigne) + ' disponible</b>' : '') + '</span></div>' +
      '<button class="fermer" data-act="fermer" aria-label="Fermer">×</button></div>' +

      '<section><h3>Installer</h3>' + blocInstaller() + '</section>' +

      '<section><h3>Version</h3>' +
      (maj || swEnAttente
        ? '<button class="bouton" data-act="maj">Mettre à jour maintenant</button>'
        : '<p class="petit">' + (versionEnLigne ? '✓ Tu as la dernière version.' : 'Vérification…') + '</p>') +
      '<details><summary>Journal des versions</summary><ul class="journal-v">' + JOURNAL.map(function (j) {
        return '<li><b>' + esc(j.v) + '</b> <span class="petit">' + esc(j.date) + '</span><br>' + esc(j.texte) + '</li>';
      }).join('') + '</ul></details></section>' +

      '<section><h3>Partager</h3>' +
      '<div class="qr" id="qrZone">' + qrSvg(lienApp()) + '</div>' +
      '<p class="lien-hub"><code>' + esc(lienApp()) + '</code></p>' +
      '<div class="ligne-boutons">' +
      '<button class="bouton" data-act="partager">Partager le lien</button>' +
      '<button class="bouton gris" data-act="copier">Copier</button>' +
      '<button class="bouton gris" data-act="qr">Télécharger le QR</button></div>' +
      '<p class="petit" id="partageInfo"></p></section>' +

      '<section><h3>Désinstaller</h3>' +
      '<p class="petit">Une appli web ne peut pas se désinstaller toute seule : c\'est le téléphone ou l\'ordinateur qui le fait.</p>' +
      '<p>' + blocDesinstaller() + '</p>' +
      '<button class="bouton refus" data-act="effacer">Vider le cache de la palette</button>' +
      '<p class="petit">Sortie de secours si la page reste sur une vieille version. Tes annotations et tes coches sont gardées. Ne touche pas aux autres applis.</p></section>';
  }

  /* ---------- fenêtre ---------- */
  var fond = null;
  function ouvrir() {
    if (!fond) {
      fond = document.createElement('div');
      fond.className = 'appli-fond';
      fond.innerHTML = '<div class="appli-fenetre" role="dialog" aria-modal="true" aria-label="Appli"></div>';
      document.body.appendChild(fond);
      fond.addEventListener('click', function (e) {
        if (e.target === fond) return fermer();
        var b = e.target.closest('[data-act]');
        if (b) agir(b.getAttribute('data-act'));
      });
      document.addEventListener('keydown', function (e) { if (e.key === 'Escape' && fond && !fond.hidden) fermer(); });
    }
    fond.hidden = false;
    rafraichir();
    verifierVersion().then(rafraichir);
  }
  function fermer() { if (fond) fond.hidden = true; }
  function rafraichir() {
    if (fond && !fond.hidden) fond.firstChild.innerHTML = contenu();
  }
  function info(t) { var p = document.getElementById('partageInfo'); if (p) p.textContent = t; }

  function copier() {
    var url = lienApp();
    if (navigator.clipboard && navigator.clipboard.writeText) {
      return navigator.clipboard.writeText(url).then(function () { info('Lien copié.'); }, function () { info('Copie impossible : sélectionne le lien ci-dessus.'); });
    }
    info('Copie impossible : sélectionne le lien ci-dessus.');
  }

  function agir(act) {
    if (act === 'fermer') return fermer();
    if (act === 'installer' && invite) {
      invite.prompt();
      invite.userChoice.then(function () { invite = null; rafraichir(); });
      return;
    }
    if (act === 'maj') return mettreAJour();
    if (act === 'partager') {
      if (navigator.share) {
        navigator.share({ title: 'Méca numérique', text: 'Couleurs d\'usinage TypeEdit de l\'atelier Publimax', url: lienApp() })
          .catch(function () { /* partage annulé */ });
      } else copier();
      return;
    }
    if (act === 'copier') return copier();
    if (act === 'qr') {
      var a = document.createElement('a');
      a.href = qrPng(lienApp()); a.download = 'palette-meca-qr.png';
      document.body.appendChild(a); a.click(); a.remove();
      return;
    }
    if (act === 'effacer') {
      if (!confirm('Vider le cache de la palette sur cet appareil ? Tes annotations sont gardées.')) return;
      var etapes = [];
      if (window.caches) etapes.push(caches.keys().then(function (ks) {
        return Promise.all(ks.filter(function (k) { return k.indexOf('pmx-palette-') === 0; }).map(function (k) { return caches.delete(k); }));
      }));
      if (navigator.serviceWorker && navigator.serviceWorker.getRegistration) {
        etapes.push(navigator.serviceWorker.getRegistration().then(function (r) { return r && r.unregister(); }));
      }
      Promise.all(etapes).then(function () { location.href = lienApp(); }, function () { location.href = lienApp(); });
    }
  }

  // Bouton ⟳ : récupère la dernière version sans fermer l'appli.
  // 1) demande au navigateur de revérifier sw.js, 2) active un nouveau service worker s'il y en a un,
  // 3) vide seulement les caches de la palette (pas ceux des autres applis github.io), 4) recharge.
  function actualiser(bouton) {
    if (bouton) bouton.classList.add('tourne');
    var fini = false;
    function recharger() { if (fini) return; fini = true; location.reload(); }
    setTimeout(recharger, 4000); // filet de sécurité : on recharge quoi qu'il arrive
    var etape = (navigator.serviceWorker && navigator.serviceWorker.getRegistration)
      ? navigator.serviceWorker.getRegistration().then(function (reg) {
          if (!reg) return null;
          return reg.update().then(function () {
            var nouveau = reg.waiting || reg.installing;
            if (!nouveau) return null;
            return new Promise(function (ok) {
              function activer() { nouveau.postMessage('ACTIVER'); ok(); }
              if (nouveau.state === 'installed') activer();
              else nouveau.addEventListener('statechange', function () { if (nouveau.state === 'installed') activer(); });
              setTimeout(ok, 2500);
            });
          });
        })
      : Promise.resolve();
    etape.catch(function () {}).then(function () {
      return window.caches ? caches.keys().then(function (ks) {
        return Promise.all(ks.filter(function (k) { return k.indexOf('pmx-palette-') === 0; }).map(function (k) { return caches.delete(k); }));
      }) : null;
    }).catch(function () {}).then(recharger);
  }

  document.addEventListener('click', function (e) {
    if (e.target.closest('[data-appli]')) { e.preventDefault(); ouvrir(); }
    var b = e.target.closest('[data-actualiser]');
    if (b) { e.preventDefault(); actualiser(b); }
  });

  // Vérification discrète au démarrage, pour afficher la pastille « mise à jour »
  setTimeout(verifierVersion, 3000);

  window.PMX_APPLI = { ouvrir: ouvrir, actualiser: actualiser };
})();
