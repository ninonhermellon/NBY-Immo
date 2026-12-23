// Calculs du simulateur, communs à l'application et à la page publique
window.NBYSIM = (() => {
  const nb = v => +String(v ?? '').replace(/\D/g, '') || 0, dec = v => Math.max(0, parseFloat(String(v ?? '').replace(/\s/g, '').replace(',', '.')) || 0);
  // Mensualité constante : capital emprunté, taux annuel en %, durée en mois
  const mensualite = (c, taux, n) => { const i = taux / 1200; return n < 1 ? 0 : i ? c * i / (1 - Math.pow(1 + i, -n)) : c / n };
  const credit = d => { const c = Math.max(0, nb(d.prix) - nb(d.apport)), n = Math.round(dec(d.duree) * 12), m = mensualite(c, dec(d.taux), n), r = nb(d.revenus); return { emprunt: c, mois: n, mensualite: Math.round(m), interets: Math.round(m * n - c), effort: r ? m / r * 100 : null } };
  const rendement = d => { const p = nb(d.prix), inv = p + nb(d.frais), brutA = nb(d.loyer) * 12, net = nb(d.loyer) * Math.max(0, 12 - dec(d.vide)) - nb(d.charges); return { investi: inv, brut: p ? brutA / p * 100 : 0, net: inv ? net / inv * 100 : 0, revenu: net, annees: net > 0 ? inv / net : null } };
  const champ = (id, k, l, v, u, money) => `<label for="${id}-${k}">${l}<span class="ch cu"><input id="${id}-${k}" name="${k}" inputmode="${money ? 'numeric' : 'decimal'}" autocomplete="off" maxlength="18" ${money ? 'data-money' : ''} value="${v ?? ''}"><span class="un1" aria-hidden="true">${u}</span></span></label>`;
  const nf = new Intl.NumberFormat('fr-FR'), n1 = new Intl.NumberFormat('fr-FR', { maximumFractionDigits: 1 }), an = v => `${n1.format(v)} an${v >= 2 ? 's' : ''}`;
  // m : 'credit' ou 'rendement'. dev : monnaie. d : valeurs de départ
  const champs = (id, m, d, dev) => m === 'credit'
    ? champ(id, 'prix', 'Prix du bien', d.prix, dev, 1) + champ(id, 'apport', 'Apport personnel', d.apport, dev, 1) + champ(id, 'taux', 'Taux de la banque par an', d.taux ?? 10, '%') + champ(id, 'duree', 'Durée du crédit', d.duree ?? 15, 'ans') + champ(id, 'revenus', 'Revenus du foyer par mois', d.revenus, dev, 1)
    : champ(id, 'prix', "Prix d'achat", d.prix, dev, 1) + champ(id, 'frais', "Frais d'achat et travaux", d.frais, dev, 1) + champ(id, 'loyer', 'Loyer attendu par mois', d.loyer, dev, 1) + champ(id, 'charges', 'Charges et taxes par an', d.charges, dev, 1) + champ(id, 'vide', 'Mois sans locataire par an', d.vide ?? 1, 'mois');
  const li = (a, b) => `<div><dt>${a}</dt><dd class="num">${b}</dd></div>`;
  const resultat = (m, d, dev) => {
    const f = v => `${nf.format(Math.round(v))} ${dev}`.replace(/\u202f/g, '\u00a0');
    if (m === 'credit') {
      const r = credit(d); if (!r.emprunt || !r.mois) return '<p class="m">Indiquez le prix et la durée pour voir la mensualité.</p>';
      return `<small>À payer chaque mois</small><strong class="num">${f(r.mensualite)}</strong><dl>${li('Somme empruntée', f(r.emprunt)) + li('Intérêts sur toute la durée', f(r.interets)) + li('Coût total du crédit', f(r.emprunt + r.interets)) + (r.effort === null ? '' : li('Part de vos revenus', n1.format(r.effort) + ' %'))}</dl>${r.effort === null ? '' : `<p class="${r.effort > 33 ? 'simb' : 'simo'}">${r.effort > 33 ? 'La mensualité dépasse un tiers des revenus. Augmentez l\'apport ou la durée.' : 'La mensualité reste sous un tiers des revenus.'}</p>`}<p class="m">Estimation hors assurance et frais de dossier. Seule la banque fixe le taux.</p>`;
    }
    const r = rendement(d); if (!r.investi || !nb(d.loyer)) return '<p class="m">Indiquez le prix et le loyer pour voir le rendement.</p>';
    return `<small>Rendement net par an</small><strong class="num">${n1.format(r.net)} %</strong><dl>${li('Rendement brut', n1.format(r.brut) + ' %') + li('Somme investie', f(r.investi)) + li('Revenu net par an', f(r.revenu)) + li('Bien remboursé en', r.annees ? an(r.annees) : 'Jamais')}</dl><p class="m">Estimation avant impôts, avec un loyer stable.</p>`;
  };
  return { credit, rendement, champs, resultat };
})();
