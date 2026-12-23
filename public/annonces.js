// Page publique : biens disponibles et demande de visite. Aucune donnée interne n'est lue ici.
(() => {
  const $ = id => document.getElementById(id), S = window.NBY, nf = new Intl.NumberFormat('fr-FR'), dlg = $('ad');
  const esc = v => String(v ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
  const maison = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 11l8-7 8 7M6 9.500V20h12V9.500M10 20v-6h4v6"/></svg>';
  let biens = [], op = '';
  const rpc = async (f, c) => {
    const r = await fetch(`${S.url}/rest/v1/rpc/${f}`, { method: 'POST', headers: { apikey: S.cle, 'content-type': 'application/json' }, body: JSON.stringify(c || {}) });
    const t = await r.text(), j = t ? JSON.parse(t) : null;
    if (!r.ok) throw { txt: j?.code === 'P0001' ? j.message : '' };
    return j;
  };
  const photo = b => /^[\w.-]+$/.test(b.photo || '') ? `<img src="${S.url}/storage/v1/object/public/photos/${b.photo}" alt="${esc(b.titre)}" loading="lazy">` : maison;
  const photos = b => [...new Set([b.photo, ...(Array.isArray(b.photos) ? b.photos : [])])].filter(n => /^[\w.-]+$/.test(n || ''));
  const prix = b => +b.prix ? nf.format(b.prix) + ' ' + (b.devise || 'FCFA') + (b.operation === 'Location' ? ' par mois' : '') : 'Prix sur demande';
  const lieu = b => [...new Set([b.quartier, b.ville].filter(Boolean))].join(', ');
  const pl = (n, m) => `${nf.format(n)} ${m}${n > 1 ? 's' : ''}`;
  const details = b => [+b.surface && nf.format(b.surface) + ' m²', +b.pieces && pl(+b.pieces, 'pièce'), +b.chambres && pl(+b.chambres, 'chambre')].filter(Boolean);

  const norm = v => String(v ?? '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().trim();
  // Carte : chargée seulement si le visiteur la demande
  let L1, carte, reperes, vus = [];
  const placer = () => {
    if (!carte) return;
    const l = vus.filter(b => b.lat != null && b.lng != null); reperes.clearLayers();
    l.forEach(b => L.marker([+b.lat, +b.lng], { title: b.titre, alt: b.titre, icon: L.divIcon({ className: '', iconSize: [0, 0], html: `<span class="rep">${esc(+b.prix ? new Intl.NumberFormat('fr-FR', { notation: 'compact' }).format(b.prix) : b.type)}</span>` }) }).on('click', () => ouvre(b)).addTo(reperes));
    if (l.length) carte.fitBounds(l.map(b => [+b.lat, +b.lng]), { padding: [40, 40], maxZoom: 14, animate: false });
  };
  async function montreCarte(bt) {
    const d = $('a-c'), on = d.hidden; bt.setAttribute('aria-pressed', on); d.hidden = !on; if (!on) return;
    try {
      await (L1 ??= new Promise((ok, ko) => { const c = document.createElement('link'), s = document.createElement('script'); c.rel = 'stylesheet'; c.href = '/vendor/leaflet-1.9.4.css'; s.src = '/vendor/leaflet-1.9.4.js'; s.onload = ok; s.onerror = () => { L1 = null; ko() }; document.head.append(c, s) }));
      if (!carte) { carte = L.map(d, { scrollWheelZoom: false }).setView([-4.2634, 15.2429], 12); carte.attributionControl.setPrefix(false); L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', { maxZoom: 19, attribution: '© <a href="https://www.openstreetmap.org/copyright" target="_blank" rel="noopener">OpenStreetMap</a>' }).addTo(carte); reperes = L.layerGroup().addTo(carte) }
      carte.invalidateSize({ animate: false }); placer();
    } catch { d.textContent = "La carte ne s'affiche pas. Vérifiez votre connexion." }
  }

  function liste() {
    const v = $('a-v').value, t = $('a-t').value, m = +$('a-p').value.replace(/\D/g, ''), q = norm($('a-q').value);
    const l = biens.filter(b => (!op || b.operation === op) && (!v || b.ville === v) && (!t || b.type === t) && (!q || norm([b.titre, b.quartier, b.arrondissement, b.ville].join(' ')).includes(q)) && (!m || +b.prix && +b.prix <= m));
    vus = l; placer();
    $('a-n').textContent = !biens.length ? "Aucun bien n'est en ligne pour le moment. Appelez l'agence de votre ville : elle vous propose les biens disponibles."
      : l.length ? pl(l.length, 'bien') + (l.length > 1 ? ' disponibles' : ' disponible') : 'Aucun bien ne correspond. Élargissez votre budget ou changez de ville.';
    $('a-l').innerHTML = l.map(b => `<button type="button" class="abi" data-id="${esc(b.id)}"><span class="ph">${photo(b)}</span><span><strong>${prix(b)}</strong><b>${esc(b.titre)}</b><span>${esc(lieu(b))}</span><span>${esc([b.type, b.operation === 'Location' ? 'à louer' : 'à vendre'].filter(Boolean).join(' '))}${details(b).length ? ', ' + esc(details(b).join(', ')) : ''}</span></span></button>`).join('');
  }
  const jour = n => { const d = new Date(Date.now() + n * 864e5); return new Date(d - d.getTimezoneOffset() * 6e4).toISOString().slice(0, 10) };
  const appel = b => b.tel ? `<a href="tel:${esc(String(b.tel).replace(/[^\d+]/g, ''))}">${esc(b.tel)}</a>` : '';

  function ouvre(b) {
    dlg.innerHTML = `<div class="dv"><button type="button" class="fe" aria-label="Fermer"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18"/></svg></button>${photos(b).length > 1 ? `<div class="gl" tabindex="0" role="group" aria-label="${photos(b).length} photos">${photos(b).map((n, i) => `<div class="ph"><img src="${S.url}/storage/v1/object/public/photos/${n}" alt="Photo ${i + 1}" loading="lazy"></div>`).join('')}</div>` : `<div class="ph">${photo(b)}</div>`}
<h2 id="ad-t">${esc(b.titre)}</h2><p class="px">${prix(b)}</p><ul class="ca"><li>${esc([b.quartier, b.arrondissement, b.ville].filter((x, i, l) => x && l.indexOf(x) === i).join(', '))}</li>${details(b).map(x => `<li><b>${esc(x)}</b></li>`).join('')}${b.etat ? `<li>${esc(b.etat)}</li>` : ''}</ul>${b.description ? `<p class="de">${esc(b.description)}</p>` : ''}
<form id="fv" data-id="${esc(b.id)}" novalidate><h3>Demander une visite</h3><label for="v-n">Votre nom<input id="v-n" name="nom" autocomplete="name" maxlength="120" required></label><label for="v-t">Téléphone<input id="v-t" name="tel" type="tel" autocomplete="tel" placeholder="+242" maxlength="30" required></label><label for="v-d">Jour souhaité<input id="v-d" name="jour" type="date" min="${jour(0)}" max="${jour(89)}"></label><label for="v-m">Moment<select id="v-m" name="moment"><option value="">Peu importe</option><option>Matin</option><option>Après-midi</option></select></label><label class="pl" for="v-x">Message<textarea id="v-x" name="texte" maxlength="1000"></textarea></label><label class="hp" aria-hidden="true">Ne pas remplir<input name="site" tabindex="-1" autocomplete="off"></label><p class="er" id="v-e" role="alert" hidden></p><div class="bas"><button class="bt en">Envoyer ma demande</button>${appel(b) ? `<span>ou appelez ${appel(b)}</span>` : ''}</div></form></div>`;
    if (!dlg.open) dlg.showModal();
    dlg.scrollTop = 0;
    history.replaceState(null, '', '#' + encodeURIComponent(b.id));
  }
  async function envoie(f) {
    const v = k => f.elements[k].value.trim(), e = $('v-e'), dit = t => { e.textContent = t; e.hidden = !t };
    dit('');
    if (v('nom').length < 2) { dit('Indiquez votre nom.'); return f.elements.nom.focus() }
    if (v('tel').replace(/\D/g, '').length < 8) { dit('Vérifiez votre numéro de téléphone.'); return f.elements.tel.focus() }
    const b = biens.find(x => x.id === f.dataset.id), bt = f.querySelector('.en');
    bt.disabled = true;
    try {
      if (!v('site')) await rpc('demander_visite', { p_bien: b.id, p_nom: v('nom'), p_tel: v('tel'), p_souhait: v('jour') || null, p_moment: v('moment') || null, p_texte: v('texte') || null });
      f.outerHTML = `<div class="su" role="status"><b>Demande envoyée</b><p>${esc((b.agence || "L'agence").replace(/^Agence/, "L'agence"))} vous rappelle pour fixer l'heure de la visite.</p>${appel(b) ? `<p>Besoin d'une réponse rapide ? Appelez ${appel(b)}.</p>` : ''}</div>`;
    } catch (x) { bt.disabled = false; dit(x?.txt || "La demande n'a pas pu être envoyée. Vérifiez votre connexion ou appelez l'agence.") }
  }
  document.addEventListener('click', e => {
    const c = e.target.closest('.abi'), s = e.target.closest('[data-op]');
    if (c) ouvre(biens.find(b => b.id === c.dataset.id));
    const k = e.target.closest('#a-b'); if (k) montreCarte(k);
    if (s) { op = s.dataset.op; document.querySelectorAll('[data-op]').forEach(x => x.setAttribute('aria-pressed', x === s)); liste() }
    if (e.target === dlg || e.target.closest('.fe')) dlg.close();
  });
  dlg.addEventListener('close', () => history.replaceState(null, '', location.pathname));
  document.addEventListener('submit', e => { e.preventDefault(); if (e.target.id === 'fv') envoie(e.target) });
  $('fa').addEventListener('input', e => { if (e.target.id === 'a-p') { const n = e.target.value.replace(/\D/g, ''); e.target.value = n ? nf.format(+n) : '' } liste() });
  // Une photo absente laisse place au dessin de la maison
  document.addEventListener('error', e => { if (e.target.tagName === 'IMG' && e.target.closest('.ph')) e.target.closest('.ph').innerHTML = maison }, true);
  rpc('annonces_publiques').then(l => {
    biens = l || [];
    for (const [id, k] of [['a-v', 'ville'], ['a-t', 'type']]) $(id).insertAdjacentHTML('beforeend', [...new Set(biens.map(b => b[k]).filter(Boolean))].sort((a, b) => a.localeCompare(b, 'fr')).map(x => `<option>${esc(x)}</option>`).join(''));
    $('fa').hidden = !biens.length; $('a-b').hidden = !biens.some(b => b.lat != null && b.lng != null);
    liste();
    const b = biens.find(x => x.id === decodeURIComponent(location.hash.slice(1)));
    if (b) ouvre(b);
  }).catch(() => { $('a-n').textContent = "Les annonces ne s'affichent pas. Vérifiez votre connexion et rechargez la page, ou appelez l'agence." });
})();
