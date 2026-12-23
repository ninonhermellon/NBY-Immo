// Appliqué avant l'affichage pour éviter un éclair de couleur.
try { document.documentElement.dataset.theme = localStorage.getItem('nby-theme') || 'light'; } catch { document.documentElement.dataset.theme = 'light'; }
// La présentation en trois écrans : complète la première fois, puis courte à chaque ouverture de l'application installée.
try {
  const vue = localStorage.getItem('nby-intro'), appli = matchMedia('(display-mode: standalone)').matches || navigator.standalone;
  if (!location.hash.startsWith('#activation') && (!vue || (appli && !sessionStorage.getItem('nby-intro') && !matchMedia('(prefers-reduced-motion: reduce)').matches)))
    document.documentElement.dataset.intro = vue ? 'courte' : 'complete';
} catch { /* stockage indisponible : pas de présentation */ }
