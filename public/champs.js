// Listes, calendriers et heures aux couleurs de NBY. Le champ d'origine reste en place :
// il garde la valeur, la saisie au clavier et la vérification. Sans prise en charge, rien ne change.
(() => {
  if (!('popover' in HTMLElement.prototype)) return;
  const CH = 'select:not([multiple]),input[type=date],input[type=month],input[type=time]', D = document;
  D.documentElement.classList.add('champs');
  const E = s => String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c])), sans = s => s.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
  const svg = d => `<svg class="i" viewBox="0 0 24 24" aria-hidden="true"><path d="${d}"/></svg>`, G = svg('M15 6l-6 6 6 6'), R = svg('M9 6l6 6-6 6'), OK = svg('M5 12.500l4.500 4.500L19 7.500'), X = svg('M6 6l12 12M18 6L6 18'), LOUPE = svg('M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14M16 16l4.500 4.500');
  const p2 = n => String(n).padStart(2, '0'), iso = (a, m, j) => { const d = new Date(a, m, j); return `${d.getFullYear()}-${p2(d.getMonth() + 1)}-${p2(d.getDate())}`; };
  const LG = (() => { try { return localStorage.getItem('nby-langue') === 'en' ? 'en-GB' : 'fr' } catch { return 'fr' } })();
  const MOIS = [...Array(12)].map((_, i) => new Date(2026, i, 1).toLocaleDateString(LG, { month: 'long' })), COURT = [...Array(12)].map((_, i) => new Date(2026, i, 1).toLocaleDateString(LG, { month: 'short' }));
  const maj = s => s[0].toUpperCase() + s.slice(1), auj = () => { const d = new Date(); return iso(d.getFullYear(), d.getMonth(), d.getDate()); };
  let pop = null, champ = null, vue = null, fin = D.documentElement;

  const genre = c => c.matches('select') ? 'liste' : c.getAttribute('type');
  const nom = c => c.getAttribute('aria-label') || [...(c.labels?.[0]?.childNodes || [])].find(n => n.textContent.trim() && !n.contains?.(c))?.textContent.trim() || 'Choisir';
  const petit = () => matchMedia('(max-width:760px)').matches;

  function ferme(rend) {
    if (!pop) return; const p = pop, c = champ; pop = champ = null;
    c.removeAttribute('aria-expanded'); p.remove(); if (rend && c.isConnected && matchMedia('(pointer:fine)').matches) c.focus({ preventScroll: true });
  }
  function valeur(v, garde) {
    const c = champ; if (!c) return; const n = c.value !== v; c.value = v;
    if (!garde) ferme(true);
    if (n) { c.dispatchEvent(new Event('input', { bubbles: true })); c.dispatchEvent(new Event('change', { bubbles: true })); }
  }
  function place() {
    if (!pop || petit()) return; const r = champ.getBoundingClientRect(), l = Math.max(r.width, vue.g === 'liste' ? 210 : 316);
    pop.style.width = Math.min(l, innerWidth - 16) + 'px'; pop.style.maxHeight = '';
    const h = pop.offsetHeight, bas = innerHeight - r.bottom - 14, haut = r.top - 14, dessus = h > bas && haut > bas;
    pop.style.maxHeight = Math.max(180, dessus ? haut : bas) + 'px';
    pop.style.left = Math.max(8, Math.min(r.left, innerWidth - pop.offsetWidth - 8)) + 'px';
    pop.style.top = (dessus ? Math.max(8, r.top - 6 - pop.offsetHeight) : r.bottom + 6) + 'px';
  }

  /* Contenus */
  const tete = t => `<div class="zpt"><b>${E(t)}</b><button type="button" class="zpx" data-p="x" aria-label="Fermer">${X}</button></div>`;
  function liste(c) {
    const o = [...c.options];
    return `${tete(nom(c))}${o.length > 9 ? `<label class="zpq">${LOUPE}<input type="text" autocomplete="off" placeholder="Rechercher" aria-label="Rechercher dans la liste"></label>` : ''}<div class="zpl" role="listbox" aria-label="${E(nom(c))}">${o.map((x, i) => `${x.parentElement.matches('optgroup') && !x.previousElementSibling ? `<small class="zpo">${E(x.parentElement.label)}</small>` : ''}<button type="button" role="option" tabindex="-1" data-p="o" data-i="${i}" aria-selected="${x.selected}" class="${x.value === '' ? 'vd' : ''}" ${x.disabled ? 'disabled' : ''}>${/^[A-Z]{2}$/.test(x.dataset.f || '') ? `<img class="drap" src="flags/${x.dataset.f.toLowerCase()}.svg" alt="" width="24" height="18">` : ''}<span>${E(x.textContent)}</span>${x.selected ? OK : ''}</button>`).join('')}<p class="zpn" hidden>Aucun résultat</p></div>`;
  }
  const hors = (c, v) => c.min && v < c.min.slice(0, v.length) || c.max && v > c.max.slice(0, v.length);
  function calendrier(c) {
    const { a, m, n } = vue, v = c.value, mois = genre(c) === 'month';
    const nav = (t, s, l) => `<div class="zpc"><button type="button" class="zpf" data-p="-" aria-label="${l[0]}">${G}</button><button type="button" class="zpm" data-p="z" ${s ? '' : 'disabled'}>${t}</button><button type="button" class="zpf" data-p="+" aria-label="${l[1]}">${R}</button></div>`;
    let h;
    if (n === 'a') { const d = a - (a % 12); h = nav(`${d} à ${d + 11}`, 0, ['Années précédentes', 'Années suivantes']) + `<div class="zpg zg3">${[...Array(12)].map((_, i) => `<button type="button" data-p="a" data-v="${d + i}" ${hors(c, String(d + i)) ? 'disabled' : ''} aria-pressed="${v.slice(0, 4) === String(d + i)}">${d + i}</button>`).join('')}</div>`; }
    else if (n === 'm') h = nav(a, 1, ['Année précédente', 'Année suivante']) + `<div class="zpg zg3">${COURT.map((t, i) => { const k = `${a}-${p2(i + 1)}`; return `<button type="button" data-p="m" data-v="${i}" aria-label="${MOIS[i]} ${a}" ${hors(c, k) ? 'disabled' : ''} class="${auj().startsWith(k) ? 'auj' : ''}" aria-pressed="${v.slice(0, 7) === k}">${maj(t)}</button>`; }).join('')}</div>`;
    else {
      const d0 = (new Date(a, m, 1).getDay() + 6) % 7, nb = new Date(a, m + 1, 0).getDate(), t = auj();
      h = nav(`${maj(MOIS[m])} ${a}`, 1, ['Mois précédent', 'Mois suivant']) + `<div class="zpg zg7">${['lun', 'mar', 'mer', 'jeu', 'ven', 'sam', 'dim'].map(x => `<small>${x}</small>`).join('')}${'<i></i>'.repeat(d0)}${[...Array(nb)].map((_, i) => { const k = iso(a, m, i + 1); return `<button type="button" data-p="j" data-v="${k}" aria-label="${new Date(a, m, i + 1).toLocaleDateString('fr', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' })}" ${hors(c, k) ? 'disabled' : ''} class="${k === t ? 'auj' : ''}" aria-pressed="${k === v}">${i + 1}</button>`; }).join('')}</div>`;
    }
    const cette = mois ? auj().slice(0, 7) : auj();
    return tete(nom(c)) + h + `<div class="zpb">${c.required || !v ? '' : '<button type="button" class="btn sm" data-p="0">Effacer</button>'}${hors(c, cette) ? '' : `<button type="button" class="btn sm" data-p="t" data-v="${cette}">${mois ? 'Ce mois-ci' : 'Aujourd\'hui'}</button>`}</div>`;
  }
  function heures(c) {
    const v = c.value;
    return `${tete(nom(c))}<div class="zpg zg4">${[...Array(27)].map((_, i) => `${p2(7 + (i >> 1))}:${i % 2 ? '30' : '00'}`).map(h => `<button type="button" data-p="h" data-v="${h}" aria-pressed="${h === v}">${h}</button>`).join('')}</div><div class="zpb pas5"><button type="button" class="zpf" data-p="h-" aria-label="Cinq minutes de moins">−</button><output>${v || '--:--'}</output><button type="button" class="zpf" data-p="h+" aria-label="Cinq minutes de plus">+</button><button type="button" class="btn sm go" data-p="ok">Valider</button></div>`;
  }
  function peint() { pop.innerHTML = vue.g === 'liste' ? liste(champ) : vue.g === 'time' ? heures(champ) : calendrier(champ); place(); }

  function ouvre(c) {
    if (c.disabled || c.readOnly) return; if (champ === c) return ferme(true); ferme();
    champ = c; const g = genre(c), d = /^\d{4}-\d\d/.test(c.value) ? c.value : c.max && c.max < auj() ? c.max : auj();
    vue = { g, a: +d.slice(0, 4), m: +d.slice(5, 7) - 1, n: g === 'month' ? 'm' : 'j' };
    pop = D.createElement('div'); pop.className = 'pop ' + (petit() ? 'feuille' : ''); pop.popover = 'manual'; pop.setAttribute('role', 'dialog'); pop.setAttribute('aria-label', nom(c));
    (c.closest('dialog') || D.body).append(pop); pop.showPopover(); c.setAttribute('aria-expanded', 'true'); peint();
    const fine = matchMedia('(pointer:fine)').matches, s = pop.querySelector('[aria-selected=true]');
    if (g === 'liste') { s?.scrollIntoView({ block: 'nearest' }); const q = pop.querySelector('.zpq input'); (fine && q || s || pop.querySelector('[role=option]'))?.focus({ preventScroll: true }); }
    else if (fine) c.focus({ preventScroll: true });
    else { pop.tabIndex = -1; pop.focus({ preventScroll: true }); }
    if (g === 'time') pop.querySelector('[aria-pressed=true]')?.scrollIntoView({ block: 'nearest' });
  }

  /* Clics : le champ laisse passer le doigt, on retrouve celui qui est visé */
  D.addEventListener('click', e => {
    const t = e.target; if (!(t instanceof Element)) return;
    const p = t.closest('.pop'); if (p) { e.stopPropagation(); e.preventDefault(); return p === pop && action(t.closest('[data-p]')); }
    if (t.matches(CH)) { e.preventDefault(); return ouvre(t); }
    const c = [...t.querySelectorAll(CH)].find(x => { const r = x.getBoundingClientRect(); return r.width > 4 && e.clientX >= r.left && e.clientX <= r.right && e.clientY >= r.top && e.clientY <= r.bottom; });
    if (c) { e.preventDefault(); e.stopPropagation(); ouvre(c); }
  }, true);
  D.addEventListener('pointerdown', e => {
    if (!pop) return; const r = pop.getBoundingClientRect(), d = e.clientX >= r.left && e.clientX <= r.right && e.clientY >= r.top && e.clientY <= r.bottom;
    if (d) return; const f = champ.getBoundingClientRect(), sur = !petit() && e.clientX >= f.left && e.clientX <= f.right && e.clientY >= f.top && e.clientY <= f.bottom;
    if (!sur) { ferme(true); if (petit()) { const stop = x => { x.preventDefault(); x.stopPropagation(); }; D.addEventListener('click', stop, { capture: true, once: true }); setTimeout(() => D.removeEventListener('click', stop, true), 400); } }
  }, true);
  function action(b) {
    if (!b || b.disabled) return; const k = b.dataset.p, v = b.dataset.v, c = champ;
    if (k === 'x') return ferme(true);
    if (k === 'o') return valeur(c.options[+b.dataset.i].value);
    if (k === 'j' || k === 't' || k === 'h') return valeur(v);
    if (k === '0') return valeur('');
    if (k === 'ok') return ferme(true);
    if (k === 'h-' || k === 'h+') { const [h, m] = (c.value || '09:00').split(':').map(Number), n = Math.max(0, Math.min(1435, h * 60 + m + (k === 'h+' ? 5 : -5))); valeur(`${p2(n / 60 | 0)}:${p2(n % 60)}`, true); const s = pop.scrollTop; peint(); pop.scrollTop = s; return; }
    if (k === 'z') vue.n = vue.n === 'j' ? 'm' : 'a';
    else if (k === '-' || k === '+') { const s = k === '+' ? 1 : -1; if (vue.n === 'j') { const d = new Date(vue.a, vue.m + s, 1); vue.a = d.getFullYear(); vue.m = d.getMonth(); } else vue.a += vue.n === 'm' ? s : 12 * s; }
    else if (k === 'a') { vue.a = +v; vue.n = 'm'; }
    else if (k === 'm') { if (vue.g === 'month') return valeur(`${vue.a}-${p2(+v + 1)}`); vue.m = +v; vue.n = 'j'; }
    peint(); if (vue.g !== 'liste') pop.querySelector(`[data-p="${k}"]`)?.focus({ preventScroll: true });
  }

  /* Clavier et recherche */
  D.addEventListener('keydown', e => {
    const t = e.target;
    if (pop && e.key === 'Escape') { e.preventDefault(); e.stopPropagation(); return ferme(true); }
    if (!pop) { if (t.matches?.('select:not([multiple])') && ([' ', 'Enter'].includes(e.key) || e.altKey && e.key === 'ArrowDown') || t.matches?.(CH) && !t.matches('select') && e.altKey && e.key === 'ArrowDown') { e.preventDefault(); ouvre(t); } return; }
    if (e.key === 'Tab') return pop.contains(t) && vue.g !== 'liste' ? 0 : ferme(true);
    if (vue.g !== 'liste') { if (e.key === 'Enter' && t === champ) { e.preventDefault(); ferme(true); } return; }
    const o = [...pop.querySelectorAll('[role=option]:not([hidden]):not(:disabled)')], i = o.indexOf(D.activeElement), va = n => { e.preventDefault(); o[Math.max(0, Math.min(o.length - 1, n))]?.focus(); };
    if (e.key === 'ArrowDown') va(i + 1); else if (e.key === 'ArrowUp') va(i - 1); else if (e.key === 'Home' && i >= 0) va(0); else if (e.key === 'End' && i >= 0) va(o.length - 1);
    else if (e.key === 'Enter' && i < 0) { e.preventDefault(); if (o.length) action(o[0]); }
    else if (e.key.length === 1 && i >= 0 && e.key !== ' ' && !e.ctrlKey && !e.metaKey) { const q = pop.querySelector('.zpq input'); if (q) q.focus(); else { const r = [...o.slice(i + 1), ...o].find(x => sans(x.textContent.trim()).startsWith(sans(e.key))); if (r) { e.preventDefault(); r.focus(); } } }
  }, true);
  D.addEventListener('input', e => {
    if (!pop) return;
    if (e.target.closest('.zpq')) { e.stopPropagation(); const q = sans(e.target.value.trim()); let n = 0; pop.querySelectorAll('.zpo').forEach(x => { x.hidden = !!q; }); for (const o of pop.querySelectorAll('[role=option]')) { o.hidden = !!q && !sans(o.textContent).includes(q); n += !o.hidden; } pop.querySelector('.zpn').hidden = !!n; return; }
    if (e.target === champ && vue.g !== 'liste' && e.isTrusted) { if (/^\d{4}-\d\d/.test(champ.value) && +champ.value.slice(0, 4) > 1900) { vue.a = +champ.value.slice(0, 4); vue.m = +champ.value.slice(5, 7) - 1; } peint(); }
  }, true);
  D.addEventListener('change', e => { if (e.target.closest?.('.zpq')) e.stopPropagation(); }, true);
  D.addEventListener('scroll', e => { if (pop && !pop.contains(e.target) && !petit()) { const r = champ.getBoundingClientRect(); if (r.bottom < 0 || r.top > innerHeight) ferme(); else place(); } }, true);
  addEventListener('resize', () => { if (pop && !petit()) place(); });
  addEventListener('hashchange', () => ferme());
  D.addEventListener('close', () => ferme(), true);
  new MutationObserver(() => { if (pop && (!champ.isConnected || !pop.isConnected)) ferme(); }).observe(fin, { childList: true, subtree: true });
})();
