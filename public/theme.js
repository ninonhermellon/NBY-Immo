// Appliqué avant l'affichage pour éviter un éclair de couleur.
try { document.documentElement.dataset.theme = localStorage.getItem('nby-theme') || 'light'; } catch { document.documentElement.dataset.theme = 'light'; }
