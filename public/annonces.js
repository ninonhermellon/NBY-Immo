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

  const FE = '<button type="button" class="fe" aria-label="Fermer"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18"/></svg></button>';
  const video = b => /^https:\/\/www\.youtube\.com\/watch\?v=([\w-]{11})$/.exec(b.video || '')?.[1] || '';
  function ouvre(b) {
    dlg.innerHTML = `<div class="dv">${FE}${photos(b).length > 1 ? `<div class="gl" tabindex="0" role="group" aria-label="${photos(b).length} photos">${photos(b).map((n, i) => `<div class="ph"><img src="${S.url}/storage/v1/object/public/photos/${n}" alt="Photo ${i + 1}" loading="lazy"></div>`).join('')}</div>` : `<div class="ph">${photo(b)}</div>`}
<h2 id="ad-t">${esc(b.titre)}</h2><p class="px">${prix(b)}</p><ul class="ca"><li>${esc([b.quartier, b.arrondissement, b.ville].filter((x, i, l) => x && l.indexOf(x) === i).join(', '))}</li>${details(b).map(x => `<li><b>${esc(x)}</b></li>`).join('')}${b.etat ? `<li>${esc(b.etat)}</li>` : ''}</ul>${b.description ? `<p class="de">${esc(b.description)}</p>` : ''}
${video(b) ? `<button type="button" class="vi" data-v="${video(b)}">Regarder la vidéo</button>` : ''}
<div class="suite">${b.operation === 'Location' ? `<button type="button" class="bt en" data-candidat="${esc(b.id)}">Déposer un dossier</button>` : ''}${b.operation === 'Vente' && +b.prix && window.NBYSIM ? `<button type="button" class="vc" data-simu="credit" data-id="${esc(b.id)}">Calculer ma mensualité</button><button type="button" class="vc" data-simu="rendement" data-id="${esc(b.id)}">Calculer le rendement</button>` : ''}</div><div id="sim"></div>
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
  // Champs communs aux formulaires publics
  const ch = (id, n, l, x = '', cl = '') => `<label class="${cl}" for="${id}">${l}<input id="${id}" name="${n}" ${x}></label>`;
  const sl = (id, n, l, o, cl = '') => `<label class="${cl}" for="${id}">${l}<select id="${id}" name="${n}">${o.map(x => Array.isArray(x) ? `<option value="${esc(x[0])}">${esc(x[1])}</option>` : `<option>${esc(x)}</option>`).join('')}</select></label>`;
  const hp = '<label class="hp" aria-hidden="true">Ne pas remplir<input name="site" tabindex="-1" autocomplete="off"></label>', argent = 'inputmode="numeric" data-money autocomplete="off" maxlength="18"';
  const montre = (h, ancre) => { dlg.innerHTML = `<div class="dv">${FE}${h}</div>`; if (!dlg.open) dlg.showModal(); dlg.scrollTop = 0; history.replaceState(null, '', ancre) };
  const err = (f, t, k) => { const e = f.querySelector('.er'); e.textContent = t; e.hidden = !t; if (t) (k && f.elements[k] || e).scrollIntoView?.({ block: 'center' }); if (k) f.elements[k].focus({ preventScroll: true }); return false };
  const nb = v => +String(v || '').replace(/\D/g, '');
  const coord = (f, v) => v('nom').length < 2 ? err(f, 'Indiquez votre nom.', 'nom') : v('tel').replace(/\D/g, '').length < 8 ? err(f, 'Vérifiez votre numéro de téléphone.', 'tel') : v('email') && !/^\S+@\S+\.\S+$/.test(v('email')) ? err(f, 'Vérifiez votre adresse email.', 'email') : true;

  // Dossier de candidature
  const PIECES = [["Pièce d'identité", 1], ['Justificatif de revenus', 1], ["Attestation de l'employeur"], ["Pièce d'identité du garant"], ['Revenus du garant']];
  function dossier(b) {
    montre(`<h2 id="ad-t">Votre dossier de candidature</h2><p class="de">${esc(b.titre)}, ${prix(b)}. L'agence compare les dossiers et vous répond par téléphone.</p>
<form id="fd" data-id="${esc(b.id)}" novalidate><h3>Vous</h3>${ch('d-n', 'nom', 'Nom et prénom', 'autocomplete="name" maxlength="120" required')}${ch('d-t', 'tel', 'Téléphone', 'type="tel" autocomplete="tel" placeholder="+242" maxlength="30" required')}${ch('d-m', 'email', 'Email', 'type="email" autocomplete="email" maxlength="160"')}${ch('d-f', 'foyer', 'Personnes au foyer', 'type="number" min="1" max="30" value="1"')}${ch('d-p', 'profession', 'Profession', 'maxlength="120"')}${ch('d-e', 'employeur', 'Employeur', 'maxlength="120"')}${ch('d-r', 'revenus', 'Revenus par mois (FCFA)', argent + ' required')}${ch('d-d', 'entree', 'Entrée souhaitée', `type="date" min="${jour(0)}" max="${jour(364)}"`)}
<h3>Votre garant</h3>${ch('d-g', 'garant_nom', 'Nom du garant', 'maxlength="120"')}${ch('d-h', 'garant_tel', 'Téléphone du garant', 'type="tel" maxlength="30"')}${ch('d-i', 'garant_revenus', 'Revenus du garant par mois (FCFA)', argent, 'pl')}
<h3>Vos pièces</h3>${PIECES.map(([n], i) => `<label class="pj" for="d-j${i}"><b>${n}</b><span>Photo ou PDF</span><input id="d-j${i}" name="p${i}" type="file" accept="image/*,application/pdf"></label>`).join('')}<label class="pl" for="d-x">Message<textarea id="d-x" name="texte" maxlength="1500"></textarea></label>${hp}<p class="pl nt">Vos pièces sont lues par l'agence seulement. Elles sont effacées après 6 mois, ou après 30 jours si le dossier n'est pas retenu.</p><p class="er" role="alert" hidden></p><div class="bas"><button class="bt en">Envoyer mon dossier</button>${appel(b) ? `<span>ou appelez ${appel(b)}</span>` : ''}</div></form>`, '#' + encodeURIComponent(b.id));
  }
  const lit = f => new Promise((ok, ko) => { const r = new FileReader; r.onload = () => ok(r.result); r.onerror = ko; r.readAsDataURL(f) });
  // Photo réduite avant l'envoi ; un PDF part tel quel
  async function piece(f) {
    if (f.type === 'application/pdf' || /\.pdf$/i.test(f.name)) { if (f.size > 8e5) throw { txt: `Le fichier « ${f.name} » dépasse 800 Ko. Envoyez une photo de chaque page à la place.` }; return (await lit(f)).replace(/^data:[^;,]*/, 'data:application/pdf') }
    let i; try { i = await createImageBitmap(f) } catch { throw { txt: `Le fichier « ${f.name} » n'est ni une photo ni un PDF.` } }
    for (const [t, q] of [[1300, .72], [1100, .6], [900, .5]]) { const s = Math.min(1, t / Math.max(i.width, i.height)), c = document.createElement('canvas'); c.width = Math.max(1, i.width * s); c.height = Math.max(1, i.height * s); const g = c.getContext('2d'); g.fillStyle = '#fff'; g.fillRect(0, 0, c.width, c.height); g.drawImage(i, 0, 0, c.width, c.height); const u = c.toDataURL('image/jpeg', q); if (u.length < 6e5) return u }
    throw { txt: `La photo « ${f.name} » est trop lourde.` };
  }
  const fini = (f, t, p) => { f.outerHTML = `<div class="su" role="status" tabindex="-1"><b>${t}</b><p>${p}</p></div>`; const x = dlg.querySelector('.su'); x.scrollIntoView({ block: 'center' }); x.focus({ preventScroll: true }) };
  const part = async (f, go) => { const b = f.querySelector('.en'), t = b.textContent; b.disabled = true; b.textContent = 'Envoi en cours…'; err(f, ''); try { await go() } catch (x) { b.disabled = false; b.textContent = t; err(f, x?.txt || "L'envoi n'a pas abouti. Vérifiez votre connexion ou appelez l'agence.") } };
  function envoieDossier(f) {
    const v = k => f.elements[k].value.trim(); err(f, '');
    if (!coord(f, v)) return; if (!nb(v('revenus'))) return err(f, 'Indiquez vos revenus par mois.', 'revenus');
    for (const [i, [n, ob]] of PIECES.entries()) if (ob && !f.elements['p' + i].files[0]) return err(f, `Ajoutez cette pièce : ${n.toLowerCase()}.`, 'p' + i);
    part(f, async () => {
      if (v('site')) return fini(f, 'Dossier envoyé', '');
      const pieces = []; for (const [i, [n]] of PIECES.entries()) { const x = f.elements['p' + i].files[0]; if (x) pieces.push({ nature: n, contenu: await piece(x) }) }
      if (pieces.reduce((t, x) => t + x.contenu.length, 0) > 34e5) throw { txt: 'Vos pièces sont trop lourdes ensemble. Remplacez les PDF par des photos.' };
      const p = { bien: f.dataset.id, pieces }; for (const k of ['nom', 'tel', 'email', 'profession', 'employeur', 'garant_nom', 'garant_tel', 'entree', 'foyer', 'texte']) p[k] = v(k); p.revenus = nb(v('revenus')); p.garant_revenus = nb(v('garant_revenus')) || '';
      await rpc('deposer_candidature', { p }); fini(f, 'Dossier envoyé', "L'agence étudie votre dossier et vous appelle.");
    });
  }

  // Confier un bien à l'agence
  const TYPES = ['Maison', 'Villa', 'Appartement', 'Immeuble', 'Parcelle', 'Bureau', 'Boutique'];
  async function confier() {
    montre(`<h2 id="ad-t">Confier votre bien</h2><p class="de">Décrivez votre bien. L'agence vous appelle, le visite et vous propose un prix.</p>
<form id="fc" novalidate><h3>Votre bien</h3>${sl('c-o', 'operation', 'Vous voulez', [['Location', 'Le louer'], ['Vente', 'Le vendre']])}${sl('c-y', 'type', 'Type de bien', TYPES)}${ch('c-v', 'ville', 'Ville', 'maxlength="80" required list="c-vl"')}<datalist id="c-vl"><option>Brazzaville<option>Pointe-Noire</datalist>${ch('c-q', 'quartier', 'Quartier', 'maxlength="120"')}${ch('c-s', 'surface', 'Surface (m²)', 'inputmode="numeric" maxlength="7"')}${ch('c-c', 'chambres', 'Chambres', 'type="number" min="0" max="200"')}${ch('c-p', 'prix', 'Prix ou loyer souhaité (FCFA)', argent, 'pl')}<label class="pl" for="c-x">Description<textarea id="c-x" name="texte" maxlength="2000"></textarea></label>
<h3>Vous</h3>${ch('c-n', 'nom', 'Nom et prénom', 'autocomplete="name" maxlength="120" required')}${ch('c-t', 'tel', 'Téléphone', 'type="tel" autocomplete="tel" placeholder="+242" maxlength="30" required')}${ch('c-m', 'email', 'Email', 'type="email" autocomplete="email" maxlength="160"')}<span id="c-a"></span>${hp}<p class="er" role="alert" hidden></p><div class="bas"><button class="bt en">Envoyer à l'agence</button></div></form>`, '#confier');
    try { const l = await rpc('agences_publiques'); if (l?.length > 1 && $('c-a')) $('c-a').outerHTML = sl('c-a', 'agence', "Agence", l.map(a => [a.id, a.nom])) } catch { }
  }
  function envoieBien(f) {
    const v = k => (f.elements[k]?.value || '').trim(); err(f, '');
    if (!v('ville')) return err(f, 'Indiquez la ville du bien.', 'ville'); if (!coord(f, v)) return;
    part(f, async () => { const p = {}; for (const k of ['agence', 'nom', 'tel', 'email', 'operation', 'type', 'ville', 'quartier', 'chambres', 'texte']) p[k] = v(k); p.surface = nb(v('surface')) || ''; p.prix = nb(v('prix')) || ''; if (!v('site')) await rpc('confier_bien', { p }); fini(f, 'Demande envoyée', "L'agence vous appelle pour visiter votre bien.") });
  }

  // Avis après une visite ou une plainte résolue, par lien personnel
  async function avis(j) {
    montre('<h2 id="ad-t">Votre avis</h2><p class="de" role="status">Chargement…</p>', '#avis-' + j);
    const dit = t => { dlg.querySelector('.de').textContent = t };
    try {
      const d = await rpc('avis_demande', { p_jeton: j }); if (!d) return dit("Ce lien n'est plus valable."); if (d.fait) return dit('Vous avez déjà donné votre avis. Merci.');
      montre(`<h2 id="ad-t">Votre avis</h2><p class="de">${esc([d.nature === 'plainte' ? 'La réponse à votre plainte' : 'Votre visite', d.bien, d.agence].filter(Boolean).join(', '))}</p><form id="fn" data-j="${esc(j)}" novalidate><fieldset class="pl et"><legend>Votre note</legend><div>${[5, 4, 3, 2, 1].map(i => `<input type="radio" name="n" value="${i}" id="n-${i}"><label for="n-${i}" aria-label="${i} sur 5">★</label>`).join('')}</div></fieldset><label class="pl" for="n-x">Commentaire<textarea id="n-x" name="texte" maxlength="1000" placeholder="Facultatif"></textarea></label><p class="er" role="alert" hidden></p><div class="bas"><button class="bt en">Envoyer mon avis</button></div></form>`, '#avis-' + j);
    } catch { dit("L'avis ne s'affiche pas. Vérifiez votre connexion et rechargez la page.") }
  }
  function envoieAvis(f) { const n = +f.elements.n.value; if (!n) return err(f, 'Choisissez une note de 1 à 5.'); part(f, async () => { await rpc('noter_avis', { p_jeton: f.dataset.j, p_note: n, p_texte: f.elements.texte.value.trim() || null }); fini(f, 'Merci pour votre avis', "Il aide l'agence à mieux vous servir.") }) }

  // Simulateur dans l'annonce
  function simule(m, b) { $('sim').innerHTML = `<form id="fs" data-m="${m}" data-dev="${esc(b.devise || 'FCFA')}" novalidate><h3>${m === 'credit' ? 'Votre crédit' : 'Rendement en location'}</h3>${NBYSIM.champs('s', m, { prix: nf.format(b.prix) }, b.devise || 'FCFA')}<div class="pl sr2" id="s-r" aria-live="polite"></div></form>`; calcule(); $('sim').scrollIntoView({ block: 'nearest', behavior: 'smooth' }) }
  const calcule = () => { const f = $('fs'), o = {}; for (const e of f.elements) if (e.name) o[e.name] = e.value; $('s-r').innerHTML = NBYSIM.resultat(f.dataset.m, o, f.dataset.dev) };
  document.addEventListener('input', e => { const t = e.target; if ('money' in t.dataset) { const n = nb(t.value); t.value = n ? nf.format(n) : '' } if (t.closest('#fs')) calcule() });
  document.addEventListener('change', e => { const t = e.target; if (t.type === 'file' && t.closest('.pj')) t.closest('.pj').querySelector('span').textContent = t.files[0]?.name || 'Photo ou PDF' });

  document.addEventListener('click', e => {
    const x = e.target.closest('[data-candidat],[data-simu],[data-v],[data-confier]');
    if (x?.dataset.candidat) return dossier(biens.find(b => b.id === x.dataset.candidat));
    if (x?.dataset.simu) return simule(x.dataset.simu, biens.find(b => b.id === x.dataset.id));
    if (x?.dataset.v) { x.outerHTML = `<iframe class="vf" src="https://www.youtube-nocookie.com/embed/${x.dataset.v}?rel=0&autoplay=1" title="Vidéo du bien" allow="fullscreen; encrypted-media; picture-in-picture" allowfullscreen referrerpolicy="strict-origin-when-cross-origin"></iframe>`; return }
    if (x && 'confier' in x.dataset) { e.preventDefault(); return confier() }
    const c = e.target.closest('.abi'), s = e.target.closest('[data-op]');
    if (c) ouvre(biens.find(b => b.id === c.dataset.id));
    const k = e.target.closest('#a-b'); if (k) montreCarte(k);
    if (s) { op = s.dataset.op; document.querySelectorAll('[data-op]').forEach(x => x.setAttribute('aria-pressed', x === s)); liste() }
    if (e.target === dlg || e.target.closest('.fe')) dlg.close();
  });
  dlg.addEventListener('close', () => { dlg.innerHTML = ''; history.replaceState(null, '', location.pathname) });
  document.addEventListener('submit', e => { e.preventDefault(); const f = { fv: envoie, fd: envoieDossier, fc: envoieBien, fn: envoieAvis }[e.target.id]; f?.(e.target) });
  $('fa').addEventListener('input', e => { if (e.target.id === 'a-p') { const n = e.target.value.replace(/\D/g, ''); e.target.value = n ? nf.format(+n) : '' } liste() });
  // Une photo absente laisse place au dessin de la maison
  document.addEventListener('error', e => { if (e.target.tagName === 'IMG' && e.target.closest('.ph')) e.target.closest('.ph').innerHTML = maison }, true);
  const lien = () => { const h = location.hash.slice(1); if (h === 'confier') confier(); else if (/^avis-[\w-]+$/.test(h)) avis(h.slice(5)) };
  lien(); addEventListener('hashchange', lien);
  rpc('annonces_publiques').then(l => {
    biens = l || [];
    for (const [id, k] of [['a-v', 'ville'], ['a-t', 'type']]) $(id).insertAdjacentHTML('beforeend', [...new Set(biens.map(b => b[k]).filter(Boolean))].sort((a, b) => a.localeCompare(b, 'fr')).map(x => `<option>${esc(x)}</option>`).join(''));
    $('fa').hidden = !biens.length; $('a-b').hidden = !biens.some(b => b.lat != null && b.lng != null);
    liste();
    const b = biens.find(x => x.id === decodeURIComponent(location.hash.slice(1)));
    if (b) ouvre(b);
  }).catch(() => { $('a-n').textContent = "Les annonces ne s'affichent pas. Vérifiez votre connexion et rechargez la page, ou appelez l'agence." });
})();
