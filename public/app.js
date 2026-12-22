{
const $=i=>document.getElementById(i);
const esc=v=>String(v??'').replace(/[&<>"']/g,c=>'&#'+c.charCodeAt(0)+';');
const ic=n=>`<svg class="i" aria-hidden="true"><use href="#${n}"/></svg>`;

/* ---------- Icônes ---------- */
const ICONS={locations:'M8 11a4.500 4.500 0 1 0 0 9 4.500 4.500 0 0 0 0-9M11.500 12.500L20 4M17 7l2.500 2.500',equipe:'M4 8h16v12H4zM9 8V5h6v3M4 13h16M12 12v3',document:'M6 3h8l4 4v14H6zM14 3v4h4M9 12h6M9 16h6',colonnes:'M4 5h16v14H4zM9.500 5v14M14.500 5v14',grille:'M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z',tri:'M8 10l4-4 4 4M8 14l4 4 4-4',haut:'M7 14l5-5 5 5',bas:'M7 10l5 5 5-5',menu:'M4 7h16M4 12h16M4 17h16',loupe:'M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14M16 16l4.500 4.500',accueil:'M4 4h7v9H4zM13 4h7v5h-7zM13 12h7v8h-7zM4 16h7v4H4z',biens:'M3 11l9-7 9 7M5 10v10h14V10M10 20v-6h4v6',visites:'M4 6h16v14H4zM4 10h16M8 3v4M16 3v4M9 15l2 2 4-4',clients:'M9 5a3.500 3.500 0 1 0 0 7 3.500 3.500 0 0 0 0-7M3 20c0-4 2.500-6 6-6s6 2 6 6M16 5.500a3.500 3.500 0 0 1 0 6.500M17.500 14.500c2.300.7 3.500 2.500 3.500 5.500',messages:'M4 5h16v12H9l-5 4zM8 9.500h8M8 13h5',analytique:'M4 20h16M7 20v-7M12 20V5M17 20v-10',parametres:'M4 7h9M17 7h3M4 17h3M11 17h9M15 4.500v5M9 14.500v5',plus:'M12 5v14M5 12h14',x:'M6 6l12 12M18 6L6 18',fleche:'M5 12h14M13 6l6 6-6 6',cle:'M8 11a4.500 4.500 0 1 0 0 9 4.500 4.500 0 0 0 0-9M11.500 12.500L20 4M17 7l2.500 2.500',stylo:'M4 20l1-4L16 5l3 3L8 19zM13 20h7',copie:'M9 9h11v11H9zM5 15H4V4h11v1',tel:'M12 4v11M7 11l5 5 5-5M5 20h14',ok:'M5 12.500l4.500 4.500L19 7.500',sortir:'M10 4H5v16h5M14 8l4 4-4 4M18 12H9',
lit:'M3 18v-6a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2v6M3 16h18M6 10V7.500A1.500 1.500 0 0 1 7.500 6h9A1.500 1.500 0 0 1 18 7.500V10',cadre:'M9 4H4v5M20 9V4h-5M15 20h5v-5M4 15v5h5M9 9h6v6H9z',pin:'M12 21s-7-6-7-11.500a7 7 0 0 1 14 0C19 15 12 21 12 21M12 7a2.500 2.500 0 1 0 0 5 2.500 2.500 0 0 0 0-5',cloche:'M6 16v-5a6 6 0 0 1 12 0v5l1.500 2h-15zM10 21h4',appel:'M5 4h4l2 5-2.500 1.500a11 11 0 0 0 5 5L15 13l5 2v4a1 1 0 0 1-1 1C10.500 20 4 13.500 4 5a1 1 0 0 1 1-1',retour:'M15 5l-7 7 7 7',partage:'M12 15V4M8 8l4-4 4 4M5 12v8h14v-8',oeil:'M2.500 12S6 5.500 12 5.500 21.500 12 21.500 12 18 18.500 12 18.500 2.500 12 2.500 12M12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6',
immeuble:'M5 21V3h9v18M14 9h5v12M3 21h18M8 7h3M8 11h3M8 15h3',parcelle:'M3 17l6-3 12 3-9 4zM12 3a4 4 0 0 1 4 4c0 3-4 6.500-4 6.500S8 10 8 7a4 4 0 0 1 4-4',boutique:'M4 9l1.500-5h13L20 9M4 9a2.700 2.700 0 0 0 5.300 0 2.700 2.700 0 0 0 5.400 0A2.700 2.700 0 0 0 20 9M5 12v8h14v-8M10 20v-5h4v5'};
$('icons').innerHTML=Object.entries(ICONS).map(([k,d])=>`<symbol id="${k}" viewBox="0 0 24 24"><path d="${d}"/></symbol>`).join('');

/* ---------- Vocabulaire ---------- */
const TYPES=['Maison','Villa','Appartement','Immeuble','Parcelle','Bureau','Boutique'], TI={Maison:'biens',Villa:'biens',Appartement:'immeuble',Immeuble:'immeuble',Parcelle:'parcelle',Bureau:'equipe',Boutique:'boutique'};
const GR={Maisons:{t:'Maisons et villas',l:['Maison','Villa'],i:'biens'},Appartements:{t:'Appartements',l:['Appartement'],i:'immeuble'},Ensembles:{t:'Immeubles et parcelles',l:['Immeuble','Parcelle'],i:'parcelle'},Locaux:{t:'Locaux',l:['Bureau','Boutique'],i:'boutique'}};
const ETATS=['Neuf','Bon état','À rafraîchir','À rénover','En construction'], NATDOC=['Titre foncier','Contrat de bail','Mandat','Plan','État des lieux',"Pièce d'identité",'Facture','Autre'];
const ROLES={responsable:'Super Administrateur',gestionnaire:"Gestionnaire d'agence",agent:'Agent'}, FONCTIONS=['Agent immobilier',"Gestionnaire d'agence","Responsable d'agence",'Comptable','Secrétaire','Chargé de visites','Gardien'];
const ARR=['Makélékélé','Bacongo','Poto-Poto','Moungali','Ouenzé','Talangaï','Mfilou','Madibou','Djiri','Lumumba','Mvou-Mvou','Tié-Tié','Loandjili','Mongo-Mpoukou','Ngoyo'];
const STAT=['Disponible','Réservé','Vendu','Loué'], ETAPES=['Contact','Visite','Offre','Signé'];
const VIEWS=[['accueil','Tableau de bord'],['biens','Biens immobiliers'],['clients','Clients'],['locations','Locations'],['visites','Visites et mandats'],['messages','Messages'],['analytique','Ventes'],['equipe','Équipe'],['parametres','Paramètres']];
const COLS=['biens','clients','locations','visites','ventes','messages','documents','affectations','employes'];
const DEF={nom:'NBY Immo',responsable:'',email:'',tel:'',ville:'Brazzaville',taux:5,objectif:0};

/* ---------- Outils ---------- */
const nf=new Intl.NumberFormat('fr-FR'), fcfa=n=>nf.format(Math.round(+n||0))+' FCFA';
const mio=n=>new Intl.NumberFormat('fr-FR',{maximumFractionDigits:1}).format((+n||0)/1e6);
const pad=n=>String(n).padStart(2,'0'), ymd=d=>`${d.getFullYear()}-${pad(d.getMonth()+1)}-${pad(d.getDate())}`;
const parse=s=>{const [y,m,d]=String(s||'').slice(0,10).split('-').map(Number);return new Date(y||2000,(m||1)-1,d||1)};
const today=()=>ymd(new Date()), addDays=(s,n)=>{const d=parse(s);d.setDate(d.getDate()+n);return ymd(d)};
const stamp=()=>{const d=new Date();return ymd(d)+'T'+pad(d.getHours())+':'+pad(d.getMinutes())};
const fd=(s,o)=>parse(s).toLocaleDateString('fr-FR',o);
const cap=s=>s.charAt(0).toUpperCase()+s.slice(1);
const jour=s=>s===today()?"Aujourd'hui":s===addDays(today(),1)?'Demain':s===addDays(today(),-1)?'Hier':cap(fd(s,{weekday:'long',day:'numeric',month:'long'}));
const mkey=(n=0)=>{const d=new Date();return ymd(new Date(d.getFullYear(),d.getMonth()-n,1)).slice(0,7)};
const sum=(a,f)=>a.reduce((t,x)=>t+(+f(x)||0),0), digits=s=>String(s??'').replace(/\D/g,'');
const norm=s=>String(s??'').normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase();
const pl=(n,s,p)=>`${nf.format(n)} ${n>1?(p||s+'s'):s}`;
const ini=s=>esc(String(s||'?').replace(/^(M|Mme|Mlle)\.?\s/,'').split(/\s+/).map(w=>w[0]||'').slice(0,2).join('').toUpperCase());

/* ---------- État ---------- */
const D=Object.fromEntries(COLS.map(c=>[c,[]]));
let R={...DEF},view='accueil',SEL=null,F={jour:'',vue:'liste',cli:'Tous',eq:'employes',vis:'avenir',msg:'traiter',per:6},ready=false,store=null,dirty=false,cur=null,ME=null,EQ=[];
const {url:URL_SB,cle:CLE}=window.NBY, sb=supabase.createClient(URL_SB,CLE), chef=()=>ME?.role==='responsable', gestion=()=>chef()||ME?.role==='gestionnaire';
const by=(c,id)=>D[c].find(x=>x.id===id), bien=id=>by('biens',id), client=id=>by('clients',id);
const bnom=(id,alt)=>bien(id)?.titre||alt||'Bien non précisé', cnom=id=>client(id)?.nom||'Client non précisé';
// Immeuble ou parcelle : un locataire par logement. Autres biens : un seul locataire à la fois.
const multi=b=>b?.type==='Immeuble'||b?.type==='Parcelle';
const etatBail=l=>l.fin&&l.fin<=today()?'Terminée':l.debut>today()?'À venir':'En cours';
const occupants=b=>D.locations.filter(l=>l.bienId===b.id&&etatBail(l)==='En cours');
// Le statut « Loué » suit les locations en cours, sans saisie.
const stat=b=>{if(b.statut==='Vendu')return 'Vendu';const n=occupants(b).length,p=multi(b)?+b.logements||Infinity:1;return n>=p?'Loué':b.statut==='Loué'&&D.locations.some(l=>l.bienId===b.id)?'Disponible':b.statut};
const actif=b=>stat(b)==='Disponible'||stat(b)==='Réservé';
const biensDe=c=>D.biens.filter(b=>b.proprietaireId===c.id), bauxDe=c=>D.locations.filter(l=>l.clientId===c.id);
const estProp=c=>c.proprietaire||biensDe(c).length>0, estLoc=c=>c.locataire||bauxDe(c).length>0;
const profils=c=>[estProp(c)&&'Propriétaire',estLoc(c)&&'Locataire',c.prospect&&'Prospect'].filter(Boolean).join(', ');
const agentsDe=b=>D.affectations.filter(a=>a.bienId===b.id).map(a=>by('employes',a.employeId)).filter(Boolean), biensAgent=e=>D.affectations.filter(a=>a.employeId===e.id).map(a=>bien(a.bienId)).filter(Boolean);
const actifs=()=>D.employes.filter(e=>e.statut==='Actif').sort((a,b)=>a.nom.localeCompare(b.nom,'fr'));
// 370 rue Albert BASSANDZA, dans la ruelle de COGEMO, Centre-ville, Poto-Poto, Brazzaville
const VOIE=/^(rue|avenue|av\.?|boulevard|bd|ruelle|impasse|allée|route|corniche|place|quai|chemin|rn ?\d)\b/i;
const rueDe=b=>[b.numero,b.rue&&(VOIE.test(b.rue)?b.rue.charAt(0).toLowerCase()+b.rue.slice(1):'rue '+b.rue)].filter(Boolean).join(' ');
const lieu=b=>[...new Set([b.quartier,b.arrondissement,b.ville].filter(Boolean))].join(', ');
const adresse=b=>[rueDe(b),b.reference&&b.reference.charAt(0).toLowerCase()+b.reference.slice(1),lieu(b)].filter(Boolean).join(', ');
const prix=b=>fcfa(b.prix)+(b.operation==='Location'?' / mois':'');
const agents=()=>[...new Set([...EQ.map(m=>m.nom),...actifs().map(e=>e.nom)])];
const interet=b=>D.visites.filter(v=>v.bienId===b.id&&v.statut!=='Annulée').length+D.clients.filter(c=>c.bienId===b.id&&c.etape!=='Perdu').length;
const hit=(...v)=>{const q=norm($('q').value.trim());return !q||norm(v.join(' ')).includes(q)};

/* ---------- Images ---------- */
// Photos des fiches d'exemple seulement ; un vrai bien sans photo affiche une icône, jamais la photo d'un autre.
const DEMO=['b1','b2','b3','b4','b5','b6','b7','b8','b9'], DIMG={b10:'agence'};
const src=b=>/^[\w.-]+$/.test(b?.photo||'')?`${URL_SB}/storage/v1/object/public/photos/${b.photo}`:b?.demo&&(DEMO.includes(b.id)||DIMG[b.id])?`img/${DIMG[b.id]||b.id}.webp`:'';
const pic=(b,alt='')=>src(b)?`<img src="${src(b)}" alt="${esc(alt)}" ${alt?'':'loading="lazy"'}>`:`<span class="nop">${ic(b?TI[b.type]||'biens':'visites')}</span>`;

/* ---------- Listes ---------- */
// Une seule liste pour toute l'application : tri, filtres, colonnes, sélection et export.
const LS={}, etatListe=k=>LS[k]??={f:{},tri:null,sel:new Set,n:50,menu:false,voir:new Set,cache:new Set((()=>{try{return JSON.parse(localStorage.getItem('nby-col-'+k))||[]}catch{return[]}})())};
let VUES={};
// Les colonnes secondaires se masquent sur les petits écrans ; « Colonnes » permet de les remettre.
const TEL=matchMedia('(max-width:900px)'),PETIT=matchMedia('(max-width:1250px)'),MOYEN=matchMedia('(max-width:1500px)');
for(const m of[TEL,PETIT,MOYEN])m.addEventListener('change',()=>later());
const pilule=(s,c)=>`<span class="tag ${c}"><i></i>${esc(s)}</span>`;
const qui=(nom,sous,img)=>`<span class="qui">${img||`<span class="av">${ini(nom)}</span>`}<span><b>${esc(nom)}</b>${sous?`<small>${esc(sous)}</small>`:''}</span></span>`;
const part=(l)=>{const t=sum(l,x=>x[1]);return t?`<div class="part">${l.filter(x=>x[1]).map(([n,v,c])=>`<div style="flex-grow:${v}"><span>${n}</span><b class="${c}" title="${esc(n)} : ${v}">${v}<small>${Math.round(v/t*100)} %</small></b></div>`).join('')}</div>`:''};
function liste(k,{rows,cols,filtres=[],trier,lien,groupe='',vide}){
  const L=etatListe(k),montree=c=>!L.cache.has(c.k)&&(L.voir.has(c.k)||!(/p3/.test(c.c)&&(TEL.matches||MOYEN.matches)||/p2/.test(c.c)&&!TEL.matches&&PETIT.matches)),vis=cols.filter(montree);
  let l=rows.filter(r=>filtres.every(f=>!L.f[f.k]||f.f(r,L.f[f.k])));
  const [tk,sens]=L.tri||trier||[],tc=cols.find(c=>c.k===tk);
  if(tc)l.sort((a,b)=>{const x=tc.v(a),y=tc.v(b),vx=x===''||x==null,vy=y===''||y==null;return vx||vy?vx-vy:(typeof x==='number'&&typeof y==='number'?x-y:String(x).localeCompare(String(y),'fr',{numeric:true}))*sens});
  const ids=new Set(l.map(r=>r.id));for(const i of L.sel)if(!ids.has(i))L.sel.delete(i);
  VUES[k]={l,cols:cols.filter(c=>!L.cache.has(c.k))};const n=L.sel.size,p=l.slice(0,L.n);
  return `<section class="lst" data-l="${k}"><div class="lbar">${filtres.map(f=>`<select id="lf-${k}-${f.k}" data-lf="${f.k}" aria-label="${esc(f.l)}" class="${L.f[f.k]?'on':''}"><option value="">${esc(f.l)}</option>${f.o.map(o=>{const [v,t]=Array.isArray(o)?o:[o,o];return `<option value="${esc(v)}" ${L.f[f.k]===v?'selected':''}>${esc(t)}</option>`}).join('')}</select>`).join('')}
  <details class="colm" ${L.menu?'open':''}><summary id="lc-${k}">${ic('colonnes')}Colonnes</summary><div>${cols.slice(1).map(c=>`<label><input type="checkbox" id="lk-${k}-${c.k}" data-lk="${c.k}" ${montree(c)?'checked':''}>${esc(c.l||'Actions')}</label>`).join('')}</div></details>
  <button class="exp" id="lx-${k}" data-act="exporter">${ic('partage')}${n?`Exporter (${n})`:'Exporter'}</button></div>
  ${n?`<div class="selb" role="status"><b>${pl(n,'ligne sélectionnée','lignes sélectionnées')}</b>${groupe}<button class="btn sm" data-act="deselect">Tout désélectionner</button></div>`:''}
  ${p.length?`<div class="tw" data-scr="t-${k}"><table class="tl"><thead><tr><th class="ck"><input type="checkbox" id="la-${k}" data-tous aria-label="Tout sélectionner" ${n&&n===l.length?'checked':''}></th>${vis.map(c=>`<th class="${c.c||''}" ${tk===c.k?`aria-sort="${sens>0?'ascending':'descending'}"`:''}>${c.v&&c.l?`<button id="lt-${k}-${c.k}" data-act="tri" data-v="${c.k}">${esc(c.l)}${ic(tk===c.k?(sens>0?'haut':'bas'):'tri')}</button>`:c.l||'<span class="sr">Actions</span>'}</th>`).join('')}</tr></thead>
  <tbody>${p.map(r=>`<tr class="${L.sel.has(r.id)?'sel':''}" data-ligne><td class="ck"><input type="checkbox" id="li-${k}-${esc(r.id)}" data-li="${esc(r.id)}" ${L.sel.has(r.id)?'checked':''} aria-label="Sélectionner"></td>${vis.map((c,i)=>{const h=c.h?c.h(r):esc(c.v(r)??''),a=i||!lien?h:lien(r,h);return `<td class="${c.c||''} ${i?'':'un'} ${h?'':'nul'}" data-t="${esc(c.l||'')}">${a||'<span class="m">–</span>'}</td>`}).join('')}</tr>`).join('')}</tbody></table></div>${l.length>p.length?`<button class="btn plusl" data-act="suite">Afficher plus (${l.length-p.length})</button>`:''}`
  :`<div class="empty">${rows.length||$('q').value?'<h2>Aucun résultat</h2><p>Modifiez les filtres ou la recherche pour élargir la liste.</p>':vide}</div>`}</section>`;
}
const vide=(t,p,col,lab,pre='')=>`<h2>${t}</h2><p>${p}</p>${col?`<button class="btn go" data-act="new" data-col="${col}" ${pre}>${ic('plus')}${lab}</button>`:''}`;
const versFiche=v=>(r,h)=>`<a class="pr" href="#${v}/${esc(r.id)}">${h}</a>`;
const versForm=c=>(r,h)=>`<button class="pr" data-act="edit" data-col="${c}" data-id="${esc(r.id)}">${h}</button>`;
const valeurs=(l,f)=>[...new Set(l.map(f).filter(Boolean))].sort((a,b)=>a.localeCompare(b,'fr'));
const courte=d=>d?fd(d,{day:'numeric',month:'short',year:'numeric'}):'';
const vig=b=>`<span class="thumb">${pic(b)}</span>`;
const onglets=(k,l)=>`<div class="chips" data-scr="${k}">${l.map(([v,t,n])=>chip(k,v,t+(n==null?'':` <small>${n}</small>`))).join('')}</div>`;

/* ---------- Vues ---------- */
const empty=(t,p,act,lab)=>`<div class="card empty">${vide(t,p,act,lab)}</div>`;
const head=(t,p,col,lab,pre='')=>`<div class="head"><div><h1>${t}</h1><p>${p}</p></div>${col?`<button class="btn go" data-act="new" data-col="${col}" ${pre}>${ic('plus')}${lab}</button>`:''}</div>`;
const chip=(k,v,l)=>`<button id="c-${k}-${norm(v).replace(/\W/g,'')}" data-act="flt" data-k="${k}" data-v="${esc(v)}" aria-pressed="${F[k]===v}">${l}</button>`;
const VT={'Confirmée':'ok','À confirmer':'g','Annulée':'b'}, ST={Disponible:'ok','Réservé':'g','Loué':''}, BT={'En cours':'ok','À venir':'g','Terminée':'x'}, ET={Contact:'x',Visite:'',Offre:'g','Signé':'ok',Perdu:'b'};
const vtag=s=>pilule(s,VT[s]??'x'), stag=b=>pilule(stat(b),ST[stat(b)]??'x');
const loc=b=>`<span class="loc">${ic('pin')}<span class="cut">${esc(lieu(b)||'Quartier à préciser')}</span></span>`;
const avenir=()=>D.visites.filter(v=>v.date>=today()&&v.statut!=='Annulée'&&v.statut!=='Effectuée').sort((a,b)=>(a.date+a.heure).localeCompare(b.date+b.heure));
const week=()=>`<div class="week" role="group" aria-label="Rendez-vous des sept prochains jours">${[...Array(7)].map((_,i)=>{const d=addDays(today(),i),n=avenir().filter(v=>v.date===d).length,t=`${jour(d)} : ${n?pl(n,'rendez-vous','rendez-vous'):'aucun rendez-vous'}`;return `<button id="j-${d}" data-act="jour" data-v="${d}" aria-pressed="${view==='visites'&&F.jour===d}" aria-label="${esc(t)}" class="${n?'on':''} ${i?'':'now'}" data-tip="${esc(t)}">${fd(d,{weekday:'short'}).slice(0,3)}<strong>${+d.slice(8)}</strong><i></i></button>`}).join('')}</div>`;
const rdv=v=>`<button class="ev" data-act="edit" data-col="visites" data-id="${esc(v.id)}"><span class="thumb">${pic(bien(v.bienId))}</span><span class="grow"><b class="cut">${esc(v.bienId?bnom(v.bienId):v.nature)}</b><small class="cut">${esc(jour(v.date))} à ${esc(v.heure)}</small><small class="cut">${esc([v.nature,v.clientId&&cnom(v.clientId)].filter(Boolean).join(' · '))}</small></span></button>`;
const carte=b=>`<a class="bien ${actif(b)?'':'off'}" href="#biens/${esc(b.id)}"><span class="pic">${pic(b)}${stag(b)}</span><span class="bd"><span class="price num">${esc(prix(b))}</span><b class="cut">${esc(b.titre)}</b>${loc(b)}<span class="sp3">${+b.pieces?`<span>${ic('grille')}${pl(+b.pieces,'pièce')}</span>`:''}${+b.surface?`<span>${ic('cadre')}${nf.format(b.surface)} m²</span>`:''}</span></span></a>`;
const prenom=()=>ME.nom.replace(/^(M|Mme|Mlle)\.?\s/,'').split(/\s+/)[0];

const V={
accueil(){
  const salut=new Date().getHours()>=18?'Bonsoir':'Bonjour',date=cap(fd(today(),{weekday:'long',day:'numeric',month:'long'}));
  if(!D.biens.length&&!D.clients.length&&!D.ventes.length)return `<section class="ban"><img src="img/agence.webp" alt=""><div><h1>Bienvenue ${esc(prenom())}</h1><p style="margin-top:8px">Ajoutez votre premier bien : le tableau de bord se remplit au fil de vos fiches, visites et ventes.</p><button class="btn" data-act="new" data-col="biens">${ic('plus')}Ajouter un bien</button></div></section>`;
  const m0=D.ventes.filter(v=>v.date?.startsWith(mkey())),m1=D.ventes.filter(v=>v.date?.startsWith(mkey(1))),c0=sum(m0,v=>v.commission),c1=sum(m1,v=>v.commission),pc=c1?(c0-c1)/c1*100:null,prev=fd(mkey(1)+'-01',{month:'long'}),obj=+R.objectif;
  const pr=D.clients.filter(c=>c.prospect),n=ETAPES.map((e,i)=>pr.filter(c=>i===0||ETAPES.indexOf(c.etape)>=i).length),mx=Math.max(1,n[0]);
  const act=D.biens.filter(actif),top=[...act].sort((x,y)=>interet(y)-interet(x)||y.prix-x.prix).slice(0,6),av=avenir(),ms=D.messages.filter(m=>!m.traite).sort((a,b)=>String(b.date).localeCompare(String(a.date)));
  return `<div class="head"><div><h1>${salut} ${esc(prenom())}</h1><p>${date}</p></div><button class="btn go" data-act="new" data-col="biens">${ic('plus')}Ajouter un bien</button></div>
  <div class="dash"><div class="stack">
  <section class="ban o1"><img src="img/agence.webp" alt=""><div><h2>Commissions de ${fd(today(),{month:'long'})}</h2><div class="big num">${fcfa(c0)}</div><p>${m0.length?pl(m0.length,'transaction conclue','transactions conclues'):'Aucune transaction ce mois-ci'}${pc===null?'':`, <b>${pc>=0?'+':'−'}${nf.format(Math.abs(Math.round(pc*10)/10))} %</b> par rapport à ${prev}`}</p>${obj?`<div class="bar" role="img" aria-label="${Math.round(c0/obj*100)} % de l'objectif"><i style="width:${Math.min(100,c0/obj*100)}%"></i></div><p><b>${Math.round(c0/obj*100)} %</b> de l'objectif de ${mio(obj)} M</p>`:''}<a class="btn" href="#analytique">Voir les ventes ${ic('fleche')}</a></div></section>
  <nav class="cats o2" aria-label="Biens actifs par type">${Object.entries(GR).map(([v,g])=>`<a href="#biens" data-act="cat" data-v="${v}"><span>${ic(g.i)}</span><span>${v==='Ensembles'?'Immeubles':v}<small>${pl(act.filter(b=>g.l.includes(b.type)).length,'actif')}</small></span></a>`).join('')}</nav>
  <section class="o3"><div class="st"><h2>Biens les plus demandés</h2><a class="link" href="#biens">Tout voir ${ic('fleche')}</a></div>${top.length?`<div class="car" data-scr="car">${top.map(b=>`<a class="ph" href="#biens/${esc(b.id)}">${pic(b)}${stag(b)}<div><b class="cut">${esc(b.titre)}</b><small>${ic('pin')}<span class="cut">${esc(lieu(b))}</span></small><span class="price num" style="color:#fff">${esc(prix(b))}</span></div></a>`).join('')}</div>`:'<div class="card m">Aucun bien disponible pour le moment.</div>'}</section>
  <section class="card o6"><h2>Parcours des clients</h2><small>Combien de contacts vont jusqu'à la signature</small><div class="fun">${ETAPES.map((e,i)=>`<div><small>${['Contacts','Visites','Offres','Signés'][i]}</small><strong>${n[i]}</strong><small>${i?`${Math.round(n[i]/mx*100)} % des contacts`:'au total'}</small><div class="t"><i style="width:${n[i]/mx*100}%"></i></div></div>`).join('')}</div></section>
  </div><div class="stack">
  <section class="card o4"><div class="st"><h2>Prochains rendez-vous</h2><a class="link" href="#visites">Agenda</a></div>${week()}${av.slice(0,4).map(rdv).join('')||'<p class="m">Rien de prévu.</p>'}<button class="btn full" style="margin-top:12px" data-act="new" data-col="visites">${ic('plus')}Planifier un rendez-vous</button></section>
  <section class="card o5"><div class="st"><h2>Messages à traiter</h2><a class="link" href="#messages">Tout voir</a></div>${ms.slice(0,3).map(m=>`<button class="ev" data-act="edit" data-col="messages" data-id="${esc(m.id)}"><span class="av">${ini(cnom(m.clientId))}</span><span class="grow"><b class="cut">${esc(cnom(m.clientId))}</b><small class="cut">${esc(m.texte)}</small></span></button>`).join('')||'<p class="m">Tout est traité.</p>'}</section>
  </div></div>`},

biens(){
  if(SEL)return fiche(bien(SEL));
  const rows=D.biens.filter(b=>hit(b.titre,adresse(b),b.type,cnom(b.proprietaireId),...agentsDe(b).map(e=>e.nom),...occupants(b).map(l=>cnom(l.clientId)))),n=s=>D.biens.filter(b=>stat(b)===s).length;
  const ph=F.vue==='photos',L=etatListe('biens');
  const cols=[{k:'titre',l:'Bien',v:b=>b.titre,h:b=>qui(b.titre,b.type,vig(b))},{k:'adresse',l:'Adresse',v:adresse,h:b=>`<span class="adr">${esc([rueDe(b),b.quartier].filter(Boolean).join(', '))}<small>${esc([b.arrondissement!==b.ville&&b.arrondissement,b.ville].filter(Boolean).join(', '))}</small></span>`,c:'p2'},
  {k:'prop',l:'Propriétaire',v:b=>cnom(b.proprietaireId),h:b=>`<a class="lk" href="#clients/${esc(b.proprietaireId)}">${esc(cnom(b.proprietaireId))}</a>`},{k:'loc',l:'Locataires',v:b=>occupants(b).map(l=>cnom(l.clientId)).join(', '),h:b=>{const o=occupants(b);return multi(b)?`${o.length}${+b.logements?' / '+b.logements:''} <small>${o.length>1?'occupés':'occupé'}</small>`:o.length?esc(cnom(o[0].clientId)):''},c:'p2'},
  {k:'surface',l:'Surface',v:b=>+b.surface||'',h:b=>+b.surface?nf.format(b.surface)+' m²':'',c:'num p3'},{k:'pieces',l:'Pièces',v:b=>+b.pieces||'',c:'num p3'},{k:'etat',l:'État',v:b=>b.etat,c:'p3'},
  {k:'prix',l:'Prix',v:b=>+b.prix,h:b=>`<b>${esc(prix(b))}</b>`,c:'num'},{k:'agents',l:'Agents',v:b=>agentsDe(b).map(e=>e.nom).join(', '),h:b=>{const a=agentsDe(b);return a.length?`<span class="avs" title="${esc(a.map(e=>e.nom).join(', '))}">${a.slice(0,3).map(e=>`<span class="av">${ini(e.nom)}</span>`).join('')}${a.length>3?`<span class="av">+${a.length-3}</span>`:''}<span class="sr">${esc(a.map(e=>e.nom).join(', '))}</span></span>`:''}},{k:'statut',l:'Statut',v:stat,h:stag}];
  const filtres=[{k:'type',l:'Type',o:[...Object.entries(GR).map(([v,g])=>[v,g.t]).filter(([v])=>v!=='Appartements'),...TYPES],f:(b,v)=>GR[v]?GR[v].l.includes(b.type):b.type===v},{k:'op',l:'Vente et location',o:[['Vente','À vendre'],['Location','À louer']],f:(b,v)=>b.operation===v},{k:'statut',l:'Statut',o:STAT,f:(b,v)=>stat(b)===v},{k:'arr',l:'Arrondissement',o:valeurs(D.biens,b=>b.arrondissement),f:(b,v)=>b.arrondissement===v},{k:'etat',l:'État',o:ETATS,f:(b,v)=>b.etat===v},{k:'agent',l:'Agent',o:[['-','Sans agent'],...D.employes.map(e=>[e.id,e.nom])],f:(b,v)=>v==='-'?!agentsDe(b).length:agentsDe(b).some(e=>e.id===v)}];
  const groupe=gestion()?`<select id="grp" aria-label="Agent à affecter"><option value="">Choisir un agent</option>${actifs().map(e=>`<option value="${esc(e.id)}">${esc(e.nom)}</option>`).join('')}</select><button class="btn sm go" data-act="affgroupe">Affecter</button>`:'';
  const lst=liste('biens',{rows,cols,filtres,trier:['titre',1],lien:versFiche('biens'),groupe,vide:vide('Votre catalogue est vide','Chaque bien garde son propriétaire, ses locataires, ses agents et ses documents.','biens','Ajouter un bien')});
  return head('Biens immobiliers',`${pl(D.biens.length,'bien','biens')}, ${pl(new Set(D.biens.map(b=>b.proprietaireId)).size,'propriétaire')}`,'biens','Ajouter')+`<div class="hautl">${part([['Disponibles',n('Disponible'),'c1'],['Loués',n('Loué'),'c2'],['Réservés',n('Réservé'),'c3'],['Vendus',n('Vendu'),'c4']])}<div class="chips">${chip('vue','liste',ic('menu')+'Liste')}${chip('vue','photos',ic('grille')+'Photos')}</div></div>`+(ph?lst.replace(/<div class="tw"[\s\S]*<\/table><\/div>/,()=>`<div class="grid">${VUES.biens.l.slice(0,L.n).map(carte).join('')}</div>`):lst)},

clients(){
  if(SEL)return ficheClient(client(SEL));
  const p=D.clients.filter(estProp),t=D.clients.filter(estLoc),r=D.clients.filter(c=>c.prospect),k=F.cli,tous=k==='Tous';
  const rows=(tous?D.clients:k==='Propriétaires'?p:k==='Locataires'?t:r).filter(c=>hit(c.nom,c.tel,c.email,c.adresse,c.recherche,c.agent,...biensDe(c).map(b=>b.titre),...bauxDe(c).map(l=>bnom(l.bienId))));
  const nom={k:'nom',l:'Nom',v:c=>c.nom,h:c=>qui(c.nom,tous?'':c.email)},tel={k:'tel',l:'Téléphone',v:c=>c.tel,c:'num'},joindre={k:'act',l:'',v:null,h:c=>`<span class="acts">${appel(c)}${wa(c)}</span>`,c:'ac'};
  const cours=c=>bauxDe(c).filter(l=>etatBail(l)==='En cours');
  const lies=(l,f)=>l.length?`${f(l[0])}${l.length>1?` <small>et ${l.length-1} autre${l.length>2?'s':''}</small>`:''}`:'';
  const cols={Tous:[nom,{k:'profil',l:'Profil',v:profils,h:c=>profils(c).split(', ').filter(Boolean).map(x=>pilule(x,{'Propriétaire':'g',Locataire:'ok'}[x]||'')).join(' ')},tel,{k:'email',l:'Email',v:c=>c.email,c:'p3'},{k:'biens',l:'Biens possédés',v:c=>biensDe(c).length||'',c:'num p2'},{k:'loues',l:'Biens loués',v:c=>cours(c).length||'',c:'num p2'},{k:'agent',l:'Agent',v:c=>c.agent,c:'p3'},joindre],
  'Propriétaires':[nom,tel,{k:'biens',l:'Biens possédés',v:c=>biensDe(c).length,h:c=>lies(biensDe(c),b=>`<a class="lk" href="#biens/${esc(b.id)}">${esc(b.titre)}</a>`)},{k:'nb',l:'Nombre',v:c=>biensDe(c).length,c:'num p2'},{k:'loc',l:'Locataires',v:c=>sum(biensDe(c),b=>occupants(b).length)||'',c:'num p2'},{k:'loyers',l:'Loyers mensuels',v:c=>sum(biensDe(c),b=>sum(occupants(b),l=>l.loyer))||'',h:c=>{const s=sum(biensDe(c),b=>sum(occupants(b),l=>l.loyer));return s?fcfa(s):''},c:'num'},{k:'adresse',l:'Adresse',v:c=>c.adresse,c:'p3'},joindre],
  Locataires:[nom,tel,{k:'loue',l:'Bien occupé',v:c=>cours(c).map(l=>bnom(l.bienId)).join(', '),h:c=>lies(cours(c),l=>`<a class="lk" href="#biens/${esc(l.bienId)}">${esc([bnom(l.bienId),l.lot].filter(Boolean).join(', '))}</a>`)},{k:'nb',l:'Biens loués',v:c=>cours(c).length,c:'num p2'},{k:'prop',l:'Propriétaire',v:c=>valeurs(cours(c),l=>cnom(bien(l.bienId)?.proprietaireId)).join(', '),c:'p2'},{k:'loyer',l:'Loyer total',v:c=>sum(cours(c),l=>l.loyer)||'',h:c=>cours(c).length?fcfa(sum(cours(c),l=>l.loyer)):'',c:'num'},{k:'st',l:'Statut',v:c=>cours(c).length?'En place':'Sans location',h:c=>cours(c).length?pilule('En place','ok'):pilule('Sans location','x')},joindre],
  Prospects:[nom,tel,{k:'bien',l:'Recherche',v:c=>c.bienId?bnom(c.bienId):c.recherche},{k:'budget',l:'Budget',v:c=>+c.budget||'',h:c=>+c.budget?fcfa(c.budget):'',c:'num p2'},{k:'agent',l:'Agent',v:c=>c.agent,c:'p2'},{k:'etape',l:'Étape',v:c=>[...ETAPES,'Perdu'].indexOf(c.etape),x:c=>c.etape,h:c=>pilule(c.etape,ET[c.etape])},{k:'suite',l:'',v:null,h:c=>{const i=ETAPES.indexOf(c.etape);return `<span class="acts">${wa(c)}${i>=0&&i<2?`<button class="btn sm" data-act="etape" data-id="${esc(c.id)}">${ETAPES[i+1]} ${ic('fleche')}</button>`:i===2?`<button class="btn sm go" data-act="vendre" data-id="${esc(c.id)}">Signer ${ic('fleche')}</button>`:''}</span>`},c:'ac'}]}[k];
  const filtres=k==='Prospects'?[{k:'etape',l:'Étape',o:[...ETAPES,'Perdu'],f:(c,v)=>c.etape===v},{k:'agent',l:'Agent',o:valeurs(r,c=>c.agent),f:(c,v)=>c.agent===v}]:k==='Locataires'?[{k:'st',l:'Statut',o:[['1','En place'],['0','Sans location']],f:(c,v)=>!!cours(c).length===(v==='1')},{k:'bien',l:'Bien occupé',o:D.biens.filter(b=>occupants(b).length).map(b=>[b.id,b.titre]),f:(c,v)=>cours(c).some(l=>l.bienId===v)}]:k==='Propriétaires'?[{k:'nb',l:'Nombre de biens',o:[['1','Un seul bien'],['2','Plusieurs biens'],['0','Aucun bien']],f:(c,v)=>Math.min(2,biensDe(c).length)===+v}]:[{k:'profil',l:'Profil',o:['Propriétaire','Locataire','Prospect'],f:(c,v)=>profils(c).includes(v)}];
  const [un,pre]={Tous:['Ajouter',''],'Propriétaires':['Ajouter','data-pre="proprietaire"'],Locataires:['Ajouter','data-pre="locataire"'],Prospects:['Ajouter','data-pre="prospect"']}[k];
  return head('Clients',`${pl(D.clients.length,'personne ou société','personnes et sociétés')}`,'clients',un,pre)+onglets('cli',[['Tous','Tous',D.clients.length],['Propriétaires','Propriétaires',p.length],['Locataires','Locataires',t.length],['Prospects','Prospects',r.length]])+
  liste('clients-'+norm(k),{rows,cols,filtres,trier:k==='Prospects'?['etape',1]:['nom',1],lien:versFiche('clients'),vide:vide('Personne ici pour le moment','Un client peut être propriétaire, locataire et prospect à la fois.','clients','Ajouter',pre)})},

locations(){
  const rows=D.locations.filter(l=>hit(cnom(l.clientId),bnom(l.bienId),l.lot,cnom(bien(l.bienId)?.proprietaireId),l.agent)),n=s=>D.locations.filter(l=>etatBail(l)===s).length,ec=D.locations.filter(l=>etatBail(l)==='En cours');
  const cols=[{k:'loc',l:'Locataire',v:l=>cnom(l.clientId),h:l=>qui(cnom(l.clientId))},{k:'bien',l:'Bien occupé',v:l=>bnom(l.bienId),h:l=>`<a class="lk" href="#biens/${esc(l.bienId)}">${esc(bnom(l.bienId))}</a>`},{k:'lot',l:'Logement',v:l=>l.lot,c:'p2'},{k:'prop',l:'Propriétaire',v:l=>cnom(bien(l.bienId)?.proprietaireId),h:l=>`<a class="lk" href="#clients/${esc(bien(l.bienId)?.proprietaireId)}">${esc(cnom(bien(l.bienId)?.proprietaireId))}</a>`,c:'p2'},{k:'loyer',l:'Loyer mensuel',v:l=>+l.loyer,h:l=>`<b>${fcfa(l.loyer)}</b>`,c:'num'},{k:'caution',l:'Caution',v:l=>+l.caution||'',h:l=>+l.caution?fcfa(l.caution):'',c:'num p3'},{k:'debut',l:'Entrée',v:l=>l.debut,h:l=>courte(l.debut),c:'num'},{k:'fin',l:'Sortie',v:l=>l.fin,h:l=>courte(l.fin),c:'num p3'},{k:'st',l:'Statut',v:etatBail,h:l=>pilule(etatBail(l),BT[etatBail(l)])}];
  return head('Locations',`${fcfa(sum(ec,l=>l.loyer))} de loyers mensuels en cours`,'locations','Ajouter')+`<div class="hautl">${part([['En cours',n('En cours'),'c1'],['À venir',n('À venir'),'c2'],['Terminées',n('Terminée'),'c4']])}</div>`+
  liste('locations',{rows,cols,trier:['debut',-1],lien:versForm('locations'),filtres:[{k:'st',l:'Statut',o:Object.keys(BT),f:(l,v)=>etatBail(l)===v},{k:'bien',l:'Bien',o:D.biens.filter(b=>D.locations.some(l=>l.bienId===b.id)).map(b=>[b.id,b.titre]),f:(l,v)=>l.bienId===v},{k:'prop',l:'Propriétaire',o:D.clients.filter(c=>biensDe(c).some(b=>D.locations.some(l=>l.bienId===b.id))).map(c=>[c.id,c.nom]),f:(l,v)=>bien(l.bienId)?.proprietaireId===v}],vide:vide('Aucune location enregistrée','Reliez un locataire à un bien, avec son loyer et sa date d\'entrée.','locations','Ajouter une location')})},

visites(){
  const passee=v=>v.date<today()&&(v.statut==='Confirmée'||v.statut==='À confirmer'),rows=D.visites.filter(v=>(F.jour?v.date===F.jour:F.vis==='avenir'?passee(v)||(v.date>=today()&&v.statut!=='Annulée'&&v.statut!=='Effectuée'):v.statut==='Effectuée'||v.statut==='Annulée')&&hit(bnom(v.bienId),cnom(v.clientId),v.agent,v.nature));
  const cols=[{k:'bien',l:'Rendez-vous',v:v=>v.bienId?bnom(v.bienId):v.nature,h:v=>qui(v.bienId?bnom(v.bienId):v.nature,v.nature,vig(bien(v.bienId)))},{k:'date',l:'Date',v:v=>v.date+' '+v.heure,h:v=>`<b>${esc(v.date===today()||v.date===addDays(today(),1)?jour(v.date):cap(fd(v.date,{weekday:'short',day:'numeric',month:'short'})))}</b> à ${esc(v.heure)}`,c:'num'},{k:'client',l:'Client',v:v=>v.clientId?cnom(v.clientId):'',h:v=>v.clientId?`<a class="lk" href="#clients/${esc(v.clientId)}">${esc(cnom(v.clientId))}</a>`:''},{k:'agent',l:'Agent',v:v=>v.agent,c:'p2'},{k:'st',l:'Statut',v:v=>v.statut,h:v=>passee(v)?pilule('À clôturer','b'):vtag(v.statut)},{k:'act',l:'',v:null,h:v=>v.statut==='À confirmer'?`<button class="btn sm" data-act="vst" data-id="${esc(v.id)}" data-v="Confirmée">Confirmer</button>`:v.statut==='Confirmée'&&v.date<=today()?`<button class="btn sm" data-act="vst" data-id="${esc(v.id)}" data-v="Effectuée">${ic('ok')}Effectuée</button>`:'',c:'ac'}];
  return head('Visites et mandats',`${pl(avenir().length,'rendez-vous','rendez-vous')} à venir`,'visites','Planifier')+`<div class="card" style="margin-bottom:18px;padding-block:14px 6px">${week()}</div><div class="chips">${F.jour?`<button data-act="jour" data-v="${F.jour}" aria-pressed="true">${esc(jour(F.jour))} ${ic('x')}</button>`:chip('vis','avenir','À venir')+chip('vis','passe','Historique')}</div>`+
  liste('visites',{rows,cols,trier:['date',F.vis==='passe'&&!F.jour?-1:1],lien:versForm('visites'),filtres:[{k:'nature',l:'Nature',o:['Visite','Signature','Mandat','Portes ouvertes'],f:(v,x)=>v.nature===x},{k:'st',l:'Statut',o:['À confirmer','Confirmée','Effectuée','Annulée'],f:(v,x)=>v.statut===x},{k:'agent',l:'Agent',o:valeurs(D.visites,v=>v.agent),f:(v,x)=>v.agent===x}],vide:vide('Aucun rendez-vous ici','Planifiez une visite, une signature ou un rendez-vous de mandat.','visites','Planifier')})},

messages(){
  const rows=D.messages.filter(m=>(F.msg==='tous'||!m.traite)&&hit(cnom(m.clientId),m.texte,m.canal));
  const cols=[{k:'client',l:'Client',v:m=>cnom(m.clientId),h:m=>qui(cnom(m.clientId))},{k:'texte',l:'Échange',v:m=>m.texte,c:'txt'},{k:'canal',l:'Canal',v:m=>`${m.canal} ${m.sens==='Envoyé'?'envoyé':'reçu'}`,c:'p2'},{k:'date',l:'Date',v:m=>String(m.date),h:m=>`${esc(cap(fd(m.date,{day:'numeric',month:'short'})))} à ${esc(String(m.date).slice(11,16))}`,c:'num'},{k:'st',l:'Statut',v:m=>m.traite?'Traité':'À traiter',h:m=>m.traite?pilule('Traité','ok'):pilule('À traiter','g')},{k:'act',l:'',v:null,h:m=>`<span class="acts">${client(m.clientId)?wa(client(m.clientId)):''}<button class="btn sm" data-act="traite" data-id="${esc(m.id)}">${m.traite?'Rouvrir':ic('ok')+'Traité'}</button></span>`,c:'ac'}];
  return head('Messages','Les échanges notés par toute l\'équipe','messages','Noter')+`<div class="chips">${chip('msg','traiter','À traiter')}${chip('msg','tous','Tous')}</div>`+
  liste('messages',{rows,cols,trier:['date',-1],lien:versForm('messages'),filtres:[{k:'canal',l:'Canal',o:['WhatsApp','Appel','SMS','Email','En agence'],f:(m,v)=>m.canal===v},{k:'sens',l:'Reçus et envoyés',o:[['Reçu','Reçus'],['Envoyé','Envoyés']],f:(m,v)=>m.sens===v}],vide:vide(F.msg==='traiter'&&D.messages.length?'Tout est traité':'Aucun échange noté','Un appel, un WhatsApp, un email : gardez une trace en une ligne.','messages','Noter un échange')})},

equipe(){
  if(SEL)return ficheEmploye(by('employes',SEL));
  const emp=F.eq==='employes',g=gestion();
  const role=u=>chef()&&u.user_id!==ME.user_id?`<select class="rol" id="ro-${esc(u.user_id)}" data-role="${esc(u.user_id)}" aria-label="Rôle de ${esc(u.nom)}">${Object.entries(ROLES).map(([v,t])=>`<option value="${v}" ${u.role===v?'selected':''}>${t}</option>`).join('')}</select>`:pilule(ROLES[u.role],u.role==='responsable'?'g':'');
  const h=`<div class="head"><div><h1>Équipe</h1><p>${pl(D.employes.length,'employé')}, ${pl(EQ.length,'compte')} de connexion</p></div>${emp?g?`<button class="btn go" data-act="new" data-col="employes">${ic('plus')}Ajouter</button>`:'':chef()?`<button class="btn go" data-act="compte">${ic('plus')}Ajouter</button>`:''}</div>`+onglets('eq',[['employes','Employés',D.employes.length],['utilisateurs','Utilisateurs',EQ.length]]);
  if(emp)return h+liste('employes',{rows:D.employes.filter(e=>hit(e.nom,e.fonction,e.tel,e.email)),trier:['nom',1],lien:versFiche('equipe'),cols:[{k:'nom',l:'Nom',v:e=>e.nom,h:e=>qui(e.nom)},{k:'fonction',l:'Fonction',v:e=>e.fonction},{k:'tel',l:'Téléphone',v:e=>e.tel,c:'num'},{k:'email',l:'Email',v:e=>e.email,c:'p3'},{k:'biens',l:'Biens affectés',v:e=>biensAgent(e).length||'',c:'num'},{k:'embauche',l:'Embauche',v:e=>e.embauche,h:e=>courte(e.embauche),c:'num p3'},{k:'compte',l:'Compte',v:e=>e.user_id?'Oui':'Non',c:'p2'},{k:'st',l:'Statut',v:e=>e.statut,h:e=>pilule(e.statut,e.statut==='Actif'?'ok':'x')}],
    filtres:[{k:'fonction',l:'Fonction',o:valeurs(D.employes,e=>e.fonction),f:(e,v)=>e.fonction===v},{k:'st',l:'Statut',o:['Actif','Inactif'],f:(e,v)=>e.statut===v}],vide:vide('Aucun employé','Ajoutez vos agents pour leur affecter des biens.',g?'employes':'','Ajouter un employé')});
  return h+liste('utilisateurs',{rows:EQ.map(u=>({...u,id:u.user_id})).filter(u=>hit(u.nom,u.email,ROLES[u.role])),trier:['nom',1],cols:[{k:'nom',l:'Nom',v:u=>u.nom,h:u=>qui(u.nom,u.user_id===ME.user_id?'Vous':'')},{k:'email',l:'Email',v:u=>u.email},{k:'role',l:'Rôle',v:u=>ROLES[u.role],h:role},{k:'cree',l:'Créé le',v:u=>u.cree,h:u=>courte(u.cree),c:'num p2'},...(chef()?[{k:'act',l:'',v:null,h:u=>u.user_id===ME.user_id?'':`<span class="acts"><button class="btn sm" data-act="mdpagent" data-id="${esc(u.user_id)}">Nouveau mot de passe</button><button class="btn sm" data-act="retirer" data-id="${esc(u.user_id)}">Retirer</button></span>`,c:'ac'}]:[])],
    filtres:[{k:'role',l:'Rôle',o:Object.entries(ROLES),f:(u,v)=>u.role===v}],vide:''})},

analytique(){
  const N=+F.per,ks=[...Array(N)].map((_,i)=>mkey(N-1-i)),pk=[...Array(N)].map((_,i)=>mkey(2*N-1-i)),inn=k=>D.ventes.filter(v=>k.includes(v.date?.slice(0,7))),l=inn(ks),p=inn(pk);
  const tot=ks.map(k=>sum(l.filter(v=>v.date.startsWith(k)),v=>v.commission)),mx=Math.max(1,...tot),c=sum(l,v=>v.commission),pc=sum(p,v=>v.commission),vt=l.filter(v=>v.operation!=='Location');
  const hb=(f,none)=>{const m={};l.forEach(v=>{const k=f(v)||none;m[k]=(m[k]||0)+(+v.commission||0)});const a=Object.entries(m).sort((x,y)=>y[1]-x[1]).slice(0,7),M=Math.max(1,...a.map(x=>x[1]));return a.map(([k,v])=>`<div class="hb"><div class="row sp"><span class="cut">${esc(k)}</span><b class="num">${mio(v)} M</b></div><div class="t"><i style="width:${v/M*100}%"></i></div></div>`).join('')||'<p class="m" style="margin-top:12px">Aucune transaction sur la période.</p>'};
  const rows=D.ventes.filter(v=>hit(v.libelle,cnom(v.clientId),v.agent,v.quartier)),cols=[{k:'bien',l:'Transaction',v:v=>v.libelle||bnom(v.bienId),h:v=>qui(v.libelle||bnom(v.bienId),v.quartier,vig(bien(v.bienId)))},{k:'date',l:'Date',v:v=>v.date,h:v=>courte(v.date),c:'num'},{k:'client',l:'Client',v:v=>v.clientId?cnom(v.clientId):'',c:'p3'},{k:'agent',l:'Agent',v:v=>v.agent,c:'p2'},{k:'montant',l:'Montant',v:v=>+v.montant,h:v=>fcfa(v.montant),c:'num'},{k:'com',l:'Commission',v:v=>+v.commission,h:v=>`<b>${fcfa(v.commission)}</b>`,c:'num'},{k:'op',l:'Type',v:v=>v.operation,h:v=>pilule(v.operation,v.operation==='Vente'?'':'g')}];
  return head('Ventes et commissions','D\'après vos transactions enregistrées','ventes','Ajouter')+(!D.ventes.length?empty('Aucune transaction enregistrée','Enregistrez une vente ou une location pour voir vos commissions mois par mois.','ventes','Enregistrer une vente'):`<div class="chips">${[6,12].map(n=>`<button id="p${n}" data-act="flt" data-k="per" data-v="${n}" aria-pressed="${N===n}">${n} mois</button>`).join('')}</div>
  <section class="card kpi"><div><small>Commissions</small><strong class="num">${fcfa(c)}</strong><small>${pc?`${c>=pc?'+':'−'}${nf.format(Math.abs(Math.round((c-pc)/pc*100)))} % sur les ${N} mois précédents`:`sur ${N} mois`}</small></div><div><small>Volume des ventes</small><strong class="num">${mio(sum(vt,v=>v.montant))} M</strong><small>${pl(vt.length,'vente')}, ${pl(l.length-vt.length,'location')}</small></div><div><small>Commission moyenne</small><strong class="num">${mio(l.length?c/l.length:0)} M</strong><small>par transaction</small></div></section>
  <section class="card"><h2>Commissions par mois</h2><small>En millions de FCFA</small><div class="cols">${ks.map((k,i)=>`<div tabindex="0" class="${i===N-1?'last':''}" data-tip="${cap(fd(k+'-01',{month:'long',year:'numeric'}))} : ${fcfa(tot[i])}">${N===6||i===N-1||tot[i]===mx?mio(tot[i]):''}<i style="height:${tot[i]/mx*86}%"></i></div>`).join('')}</div><div class="xs">${ks.map(k=>`<span>${N===6?fd(k+'-01',{month:'short'}):fd(k+'-01',{month:'narrow'})}</span>`).join('')}</div></section>
  <div class="two"><section class="card"><h2>Par agent</h2>${hb(v=>v.agent,'Non attribué')}</section><section class="card"><h2>Par quartier</h2>${hb(v=>v.quartier,'Non précisé')}</section></div>
  <h2 class="day">Transactions</h2>${liste('ventes',{rows,cols,trier:['date',-1],lien:versForm('ventes'),filtres:[{k:'op',l:'Vente et location',o:['Vente','Location'],f:(v,x)=>v.operation===x},{k:'agent',l:'Agent',o:valeurs(D.ventes,v=>v.agent),f:(v,x)=>v.agent===x}],vide:''})}`)},

parametres(){
  const demo=COLS.reduce((t,c)=>t+D[c].filter(x=>x.demo).length,0),th=document.documentElement.dataset.theme;
  return head('Paramètres',chef()?"L'agence et votre compte":'Votre compte')+`<div class="two" style="margin-top:0;align-items:start"><div class="stack">${chef()?`<form class="card pose" id="setf"><h2>L'agence</h2>${fields(SET,R,'r-')}<div class="df"><button class="btn go">Enregistrer</button></div></form>`:''}
  <form class="card pose" id="mdpf"><h2>Mot de passe</h2><input type="hidden" autocomplete="username" value="${esc(ME.email)}"><div class="form"><label class="full" for="mdp">Nouveau mot de passe<input id="mdp" type="password" autocomplete="new-password" minlength="10" required><small>Dix caractères au minimum.</small></label></div><div class="df"><button class="btn go">Changer</button></div></form></div>
  <div class="stack"><section class="card"><h2>Apparence</h2><div class="chips" style="margin:12px 0 0;padding-inline:0">${[['light','Clair'],['dark','Sombre'],['auto','Auto']].map(([v,t])=>`<button id="th-${v}" data-act="theme" data-v="${v}" aria-pressed="${th===v}">${t}</button>`).join('')}</div></section>
  ${demo&&gestion()?`<section class="card"><h2>Données d'exemple</h2><p class="m" style="margin:4px 0 14px">${pl(demo,'fiche fictive','fiches fictives')} pour découvrir l'application. Vos propres fiches ne seront pas touchées.</p><button class="btn" id="wipe" data-act="wipe">Effacer les exemples</button></section>`:''}
  </div></div>`}
};
const introuvable=(t,h)=>empty(t,'La fiche a peut-être été supprimée par un membre de l\'équipe.')+`<p style="text-align:center;margin-top:16px"><a class="btn" href="#${h}">Revenir à la liste</a></p>`;
const ligneBien=b=>`<a class="ev" href="#biens/${esc(b.id)}">${vig(b)}<span class="grow"><b class="cut">${esc(b.titre)}</b><small class="cut">${esc(b.type)} · ${esc(lieu(b))}</small></span>${stag(b)}</a>`;
const manque=b=>[!src(b)&&'la photo',!D.documents.some(d=>d.bienId===b.id)&&'un document',!b.description&&'la description',!b.etat&&"l'état",!+b.surface&&'la surface',!b.rue&&'la rue',!b.arrondissement&&"l'arrondissement",!agentsDe(b).length&&'un agent',multi(b)&&!occupants(b).length&&'un locataire'].filter(Boolean);
const poids=n=>n>1e6?nf.format(Math.round(n/1e5)/10)+' Mo':Math.max(1,Math.round(n/1e3))+' Ko';
function fiche(b){
  if(!b)return introuvable('Ce bien n\'existe plus','biens');
  const id=esc(b.id),vs=D.visites.filter(v=>v.bienId===b.id).sort((x,y)=>(y.date+y.heure).localeCompare(x.date+x.heure)),cs=D.clients.filter(c=>c.bienId===b.id&&c.prospect&&c.etape!=='Perdu'),loue=b.operation==='Location',ag=agentsDe(b),libres=actifs().filter(e=>!ag.includes(e)),docs=D.documents.filter(d=>d.bienId===b.id),bx=D.locations.filter(l=>l.bienId===b.id).sort((x,y)=>(etatBail(x)==='Terminée')-(etatBail(y)==='Terminée')||String(x.lot).localeCompare(String(y.lot),'fr',{numeric:true})),oc=occupants(b),plein=stat(b)==='Loué'&&oc.length,mq=manque(b),p=client(b.proprietaireId);
  const sp=[[TI[b.type],b.type,loue?'À louer':'À vendre'],+b.surface&&['cadre',nf.format(b.surface)+' m²',+b.longueur&&+b.largeur?`${nf.format(b.longueur)} × ${nf.format(b.largeur)} m`:'Surface'],+b.pieces&&['grille',nf.format(b.pieces),(+b.pieces>1?'Pièces':'Pièce')+(+b.chambres?`, dont ${pl(+b.chambres,'chambre')}`:'')],!+b.pieces&&+b.chambres&&['lit',nf.format(b.chambres),'Chambres'],+b.logements&&['immeuble',`${oc.length} / ${b.logements}`,'Logements occupés'],b.etat&&['ok',b.etat,'État']].filter(Boolean);
  return `<div class="fic"><div class="stack">
  <div class="vue"><a class="ico" href="#biens" aria-label="Retour aux biens">${ic('retour')}</a>${src(b)?pic(b,b.titre):`<span class="nop">${ic(TI[b.type]||'biens')}<button class="btn" data-act="edit" data-col="biens" data-id="${id}">${ic('plus')}Ajouter une photo</button></span>`}</div>
  <div class="stack" style="order:3"><div class="specs">${sp.map(([i,v,l])=>`<div>${ic(i)}<b>${esc(v)}</b><small>${l}</small></div>`).join('')}</div>
  <section class="card"><div class="st"><h2>${multi(b)?`Locataires (${oc.length})`:'Locataire'}</h2>${b.statut!=='Vendu'&&(multi(b)||!oc.length)?`<button class="btn sm" data-act="louer" data-id="${id}">${ic('plus')}Ajouter</button>`:''}</div>${bx.map(l=>`<button class="ev" data-act="edit" data-col="locations" data-id="${esc(l.id)}"><span class="av">${ini(cnom(l.clientId))}</span><span class="grow"><b class="cut">${esc(cnom(l.clientId))}</b><small class="cut">${esc([l.lot,fcfa(l.loyer)+' / mois','depuis le '+courte(l.debut)].filter(Boolean).join(' · '))}</small></span>${pilule(etatBail(l),BT[etatBail(l)])}</button>`).join('')||`<p class="m">${multi(b)?'Aucun logement occupé. Ajoutez un locataire par logement.':'Aucun locataire dans ce bien.'}</p>`}</section>
  <section class="card"><div class="st"><h2>Documents</h2></div>${docs.map(d=>`<div class="ev"><span class="av">${ic('document')}</span><button class="grow" data-act="telecharger" data-id="${esc(d.id)}"><b class="cut">${esc(d.nom)}</b><small class="cut">${esc([d.nature,+d.taille&&poids(+d.taille),courte(d.cree)].filter(Boolean).join(' · '))}</small></button><button class="btn sm" data-act="supdoc" data-id="${esc(d.id)}" aria-label="Supprimer ${esc(d.nom)}">Supprimer</button></div>`).join('')||'<p class="m">Titre foncier, contrat de bail, mandat, plan…</p>'}
  <div class="adoc"><select id="dnat" aria-label="Nature du document">${NATDOC.map(n=>`<option>${n}</option>`).join('')}</select><label class="btn">${ic('plus')}Ajouter un fichier<input type="file" id="dfic" data-doc="${id}" accept=".pdf,.doc,.docx,image/jpeg,image/png,image/webp"></label><small>PDF, Word ou image, 15 Mo au maximum.</small></div></section>
  <section class="card"><h2 style="margin-bottom:8px">Description</h2><p class="desc">${b.description?esc(b.description):'<span class="m">Aucune description. Ajoutez-en une pour compléter l\'annonce.</span>'}</p></section>
  <div class="two" style="margin:0;align-items:start"><section class="card"><h2 style="margin-bottom:6px">Clients intéressés</h2>${cs.map(c=>`<a class="ev" href="#clients/${esc(c.id)}"><span class="av">${ini(c.nom)}</span><span class="grow"><b class="cut">${esc(c.nom)}</b><small class="cut">Étape : ${esc(c.etape.toLowerCase())}${+c.budget?' · '+fcfa(c.budget):''}</small></span></a>`).join('')||'<p class="m">Aucun prospect pour ce bien.</p>'}</section>
  <section class="card"><h2 style="margin-bottom:6px">Rendez-vous</h2>${vs.map(v=>`<button class="ev" data-act="edit" data-col="visites" data-id="${esc(v.id)}"><span class="grow"><b class="cut">${esc(cap(fd(v.date,{weekday:'short',day:'numeric',month:'short'})))} à ${esc(v.heure)}</b><small class="cut">${esc([v.nature,v.clientId&&cnom(v.clientId)].filter(Boolean).join(' · '))}</small></span>${vtag(v.statut)}</button>`).join('')||'<p class="m">Aucun rendez-vous pour ce bien.</p>'}</section></div></div>
  </div>
  <aside class="cote stack"><section class="card stack"><div><h1>${esc(b.titre)}</h1><p class="adrf">${ic('pin')}<span>${esc(adresse(b)||'Adresse à préciser')}</span></p><div class="pp num" style="margin-top:12px">${esc(prix(b))}</div></div>
  <dl><div><dt><label for="fst">Statut</label></dt><dd>${plein?stag(b):`<select id="fst" data-statut="${id}">${STAT.map(s=>`<option ${s===stat(b)?'selected':''}>${s}</option>`).join('')}</select>`}</dd></div><div><dt>Propriétaire</dt><dd>${p?`<a class="lk" href="#clients/${esc(p.id)}">${esc(p.nom)}</a>`:'À préciser'}</dd></div><div><dt>Mandat</dt><dd>${esc(b.mandat||'À préciser')}</dd></div><div><dt>Commission estimée</dt><dd class="num">${fcfa(comm(b))}</dd></div></dl>
  <div class="actb"><button class="btn go" data-act="planifier" data-id="${id}">${ic('visites')}Planifier une visite</button><button class="btn" data-act="annonce" data-id="${id}" aria-label="Partager l'annonce">${ic('partage')}Partager</button><button class="btn" data-act="edit" data-col="biens" data-id="${id}" aria-label="Modifier le bien">${ic('stylo')}Modifier</button></div>
  ${!loue&&actif(b)?`<button class="btn full" data-act="conclure" data-id="${id}">${ic('ok')}Enregistrer la vente</button>`:''}
  ${mq.length?`<p class="incomplet"><b>Fiche à compléter</b>Il manque ${esc(mq.length>1?mq.slice(0,-1).join(', ')+' et '+mq.at(-1):mq[0])}.</p>`:''}</section>
  <section class="card"><h2 style="margin-bottom:6px">Agents affectés</h2>${ag.map(e=>`<div class="ev"><span class="av">${ini(e.nom)}</span><a class="grow nu" href="#equipe/${esc(e.id)}"><b class="cut">${esc(e.nom)}</b><small class="cut">${esc(e.fonction)}</small></a>${gestion()?`<button class="btn sm" data-act="revoquer" data-b="${id}" data-e="${esc(e.id)}" aria-label="Révoquer ${esc(e.nom)}">Révoquer</button>`:''}</div>`).join('')||'<p class="m">Aucun agent affecté.</p>'}${gestion()&&libres.length?`<div class="adoc"><select id="aff" aria-label="Agent à attribuer">${libres.map(e=>`<option value="${esc(e.id)}">${esc(e.nom)}</option>`).join('')}</select><button class="btn" data-act="attribuer" data-b="${id}">${ic('plus')}Attribuer</button></div>`:''}</section></aside></div>`}
const enTete=(v,nom,tags,acts)=>`<div class="ftete card"><a class="ico" href="#${v}" aria-label="Revenir à la liste">${ic('retour')}</a><span class="av">${ini(nom)}</span><div class="grow"><h1>${esc(nom)}</h1><div class="row wrap" style="gap:6px;margin-top:5px">${tags}</div></div><div class="acts">${acts}</div></div>`;
const infos=l=>`<section class="card"><h2 style="margin-bottom:14px">Informations</h2><dl>${l.map(([a,b])=>`<div><dt>${a}</dt><dd style="overflow-wrap:anywhere">${b||'<span class="m">Non précisé</span>'}</dd></div>`).join('')}</dl></section>`;
function ficheClient(c){
  if(!c)return introuvable('Ce client n\'existe plus','clients');
  const bs=biensDe(c),bx=bauxDe(c).sort((a,b)=>b.debut.localeCompare(a.debut)),ms=D.messages.filter(m=>m.clientId===c.id).sort((a,b)=>String(b.date).localeCompare(String(a.date))).slice(0,5),tn=bs.flatMap(b=>occupants(b).map(l=>[b,l]));
  return `<div class="stack">${enTete('clients',c.nom,profils(c).split(', ').filter(Boolean).map(x=>pilule(x,{'Propriétaire':'g',Locataire:'ok'}[x]||'')).join(''),`${appel(c)}${wa(c)}<button class="btn" data-act="edit" data-col="clients" data-id="${esc(c.id)}">${ic('stylo')}Modifier</button>`)}
  <div class="two" style="margin:0;align-items:start">${infos([['Téléphone',esc(c.tel)],['Email',esc(c.email)],['Adresse',esc(c.adresse)],...(c.prospect?[['Étape',pilule(c.etape,ET[c.etape])],['Recherche',esc(c.recherche)],['Budget',+c.budget?fcfa(c.budget):''],['Agent',esc(c.agent)]]:[]),...(c.notes?[['Notes',esc(c.notes)]]:[])])}
  ${estProp(c)?`<section class="card"><div class="st"><h2>Biens possédés (${bs.length})</h2><button class="btn sm" data-act="new" data-col="biens" data-prop="${esc(c.id)}">${ic('plus')}Ajouter</button></div>${bs.map(ligneBien).join('')||'<p class="m">Aucun bien pour le moment.</p>'}</section>
  <section class="card"><h2 style="margin-bottom:6px">Locataires de ses biens (${tn.length})</h2>${tn.length?`<p class="m">${fcfa(sum(tn,x=>x[1].loyer))} de loyers mensuels</p>`:''}${tn.map(([b,l])=>`<a class="ev" href="#clients/${esc(l.clientId)}"><span class="av">${ini(cnom(l.clientId))}</span><span class="grow"><b class="cut">${esc(cnom(l.clientId))}</b><small class="cut">${esc([b.titre,l.lot].filter(Boolean).join(', '))}</small></span><b class="num">${fcfa(l.loyer)}</b></a>`).join('')||'<p class="m">Aucun locataire en place.</p>'}</section>`:''}
  ${estLoc(c)?`<section class="card"><div class="st"><h2>Biens loués (${bx.filter(l=>etatBail(l)==='En cours').length})</h2><button class="btn sm" data-act="new" data-col="locations" data-cli="${esc(c.id)}">${ic('plus')}Ajouter</button></div>${bx.map(l=>`<button class="ev" data-act="edit" data-col="locations" data-id="${esc(l.id)}">${vig(bien(l.bienId))}<span class="grow"><b class="cut">${esc([bnom(l.bienId),l.lot].filter(Boolean).join(', '))}</b><small class="cut">${fcfa(l.loyer)} / mois · chez ${esc(cnom(bien(l.bienId)?.proprietaireId))}</small></span>${pilule(etatBail(l),BT[etatBail(l)])}</button>`).join('')||'<p class="m">Aucune location pour le moment.</p>'}</section>`:''}
  ${ms.length?`<section class="card"><h2 style="margin-bottom:6px">Derniers échanges</h2>${ms.map(m=>`<button class="ev" data-act="edit" data-col="messages" data-id="${esc(m.id)}"><span class="grow"><b class="cut">${esc(m.texte)}</b><small>${esc(m.canal)}, ${esc(courte(m.date))}</small></span></button>`).join('')}</section>`:''}</div></div>`}
function ficheEmploye(e){
  if(!e)return introuvable('Cet employé n\'existe plus','equipe');
  const bs=biensAgent(e),u=EQ.find(x=>x.user_id===e.user_id);
  return `<div class="stack">${enTete('equipe',e.nom,pilule(e.fonction,'')+pilule(e.statut,e.statut==='Actif'?'ok':'x'),`${appel(e)}${wa(e)}${gestion()?`<button class="btn" data-act="edit" data-col="employes" data-id="${esc(e.id)}">${ic('stylo')}Modifier</button>`:''}`)}
  <div class="two" style="margin:0;align-items:start">${infos([['Téléphone',esc(e.tel)],['Email',esc(e.email)],['Embauche',courte(e.embauche)],['Compte de connexion',u?esc(ROLES[u.role]):'Aucun'],...(e.notes?[['Notes',esc(e.notes)]]:[])])}
  <section class="card"><h2 style="margin-bottom:6px">Biens affectés (${bs.length})</h2>${bs.map(b=>`<div class="row">${ligneBien(b)}${gestion()?`<button class="btn sm" data-act="revoquer" data-b="${esc(b.id)}" data-e="${esc(e.id)}">Révoquer</button>`:''}</div>`).join('')||'<p class="m">Aucun bien affecté.</p>'}</section></div></div>`}
const appel=c=>digits(c.tel).length>7?`<a class="ico" href="tel:+${digits(c.tel)}" aria-label="Appeler ${esc(c.nom)}" title="Appeler">${ic('appel')}</a>`:'';
const wa=c=>digits(c.tel).length>7?`<a class="btn sm" href="https://wa.me/${digits(c.tel)}" target="_blank" rel="noopener">WhatsApp</a>`:'';
const comm=b=>b.operation==='Location'?+b.prix:(+b.prix||0)*(+R.taux||0)/100;

/* ---------- Affichage ---------- */
const COURT={accueil:'Accueil',biens:'Biens',visites:'Visites',clients:'Clients',locations:'Locations',messages:'Messages',analytique:'Ventes',equipe:'Équipe',parametres:'Réglages'};
const attente=()=>D.messages.filter(m=>!m.traite).length;
function chrome(){
  const hot=attente(),cnt={biens:D.biens.filter(actif).length,visites:avenir().length,clients:D.clients.length,locations:D.locations.filter(l=>etatBail(l)==='En cours').length},cr=k=>k===view?'aria-current="page"':'';
  $('nav').innerHTML=VIEWS.map(([k,t])=>`<a href="#${k}" ${cr(k)}>${ic(k)}<span class="long">${t}</span><span class="court">${COURT[k]}</span>${k==='messages'&&hot?`<b class="hot">${hot}</b>`:cnt[k]?`<b>${cnt[k]}</b>`:''}</a>`).join('');
  $('tabs').innerHTML=['accueil','biens','clients','visites'].map(k=>`<a href="#${k}" ${cr(k)}>${ic(k)}${COURT[k]}</a>`).join('')+`<button data-act="plus" aria-haspopup="dialog" ${['locations','messages','analytique','equipe','parametres'].includes(view)?'aria-current="true"':''}>${ic('menu')}Plus${hot?`<b>${hot}</b>`:''}</button>`;
  $('who').textContent=ME.nom;$('role').textContent=ROLES[ME.role];$('meav').innerHTML=ini(ME.nom);
  $('bell').innerHTML=ic('cloche')+(hot?`<b>${hot}</b>`:'');$('bell').setAttribute('aria-label',hot?pl(hot,'message à traiter','messages à traiter'):'Messages');
  $('q').placeholder={visites:'Rechercher un rendez-vous',clients:'Rechercher un client',messages:'Rechercher un échange',analytique:'Rechercher une vente',locations:'Rechercher une location',equipe:'Rechercher dans l\'équipe'}[view]||'Rechercher un bien, un quartier';
  document.body.dataset.page=SEL&&view==='biens'?'fiche':view;document.title=(SEL&&(bien(SEL)?.titre||client(SEL)?.nom||by('employes',SEL)?.nom)||VIEWS.find(v=>v[0]===view)[1])+' · '+(R.nom||'NBY Immo');
}
let queued=0,listeY=0,listeV='';
const later=()=>{if(!queued)queued=requestAnimationFrame(()=>{queued=0;draw()})};
function draw(){
  if(!ready)return;chrome();
  if(view==='parametres'&&dirty)return;
  VUES={};const f=document.activeElement?.closest?.('#view')&&document.activeElement.id,pos=[...document.querySelectorAll('[data-scr]')].map(e=>[e.dataset.scr,e.scrollLeft]);
  $('view').innerHTML=V[view]();if(f)$(f)?.focus({preventScroll:true});for(const [k,x] of pos)if(x)document.querySelector(`[data-scr=${k}]`)?.scrollTo(x,0);
}
const lireHash=()=>{const [h,id]=location.hash.slice(1).split('/');return V[h]?[h,['biens','clients','equipe'].includes(h)&&id?decodeURIComponent(id):null]:['accueil',null]};
function route(){if(!ready)return;const [n,id]=lireHash();if($('dlg').open)close();if(n===view&&id===SEL)return;
  const retour=SEL&&n===view&&!id&&listeV===n;if(id&&!SEL&&n===view){listeY=scrollY;listeV=n}
  if(n!==view)$('q').value='';if(n!=='visites')F.jour='';view=n;SEL=id;dirty=false;draw();scrollTo(0,retour?listeY:0);$('view').focus({preventScroll:true})}
let tt;function toast(t,act){clearTimeout(tt);const e=$('toast');e.textContent=t;if(act){const b=document.createElement('button');b.textContent='Annuler';b.onclick=()=>{e.hidden=true;act()};e.append(b)}else e.style.paddingRight='18px';if(act)e.style.paddingRight='';e.hidden=false;tt=setTimeout(()=>e.hidden=true,act?8000:4000)}
const note=t=>{$('note').textContent=t||'';$('note').hidden=!t};

/* ---------- Enregistrement ---------- */
const why=e=>e?.code==='P0001'?e.message:e?.code==='23505'?'Cette information est déjà enregistrée.':e?.code==='23503'||e?.code==='23001'?"Cette fiche est encore liée à un bien, une location ou un document. Retirez d'abord ce lien.":e?.code==='42501'||e?.code==='PGRST116'?"Cette fiche n'existe plus ou vous n'y avez pas accès.":e?.code?.startsWith?.('23')?'Une valeur saisie est refusée. Vérifiez les champs.':'Enregistrement impossible. Vérifiez votre connexion et réessayez.';
const CH={biens:['titre','type','operation','prix','statut','etat','proprietaireId','mandat','surface','longueur','largeur','pieces','chambres','logements','numero','rue','reference','quartier','arrondissement','ville','description','photo'],clients:['nom','tel','email','adresse','prospect','proprietaire','locataire','etape','budget','agent','recherche','notes','bienId'],locations:['bienId','clientId','lot','loyer','caution','debut','fin','agent','notes'],visites:['nature','statut','date','heure','bienId','clientId','agent','notes'],ventes:['libelle','quartier','operation','date','montant','commission','bienId','clientId','agent'],messages:['clientId','canal','sens','texte','date','traite'],documents:['bienId','nature','nom','fichier','taille'],affectations:['bienId','employeId'],employes:['nom','fonction','tel','email','embauche','statut','notes','user_id'],reglages:['nom','responsable','email','tel','ville','taux','objectif']};
const JS={bien_id:'bienId',client_id:'clientId',proprietaire_id:'proprietaireId',employe_id:'employeId'},SQ=Object.fromEntries(Object.entries(JS).map(([a,b])=>[b,a]));
const sql=k=>SQ[k]||k;
const vers=(t,o)=>{const r={};for(const k of[...CH[t],'demo','cree','id'])if(o[k]!==undefined)r[sql(k)]=o[k]===''?null:o[k];return r};
const lire=r=>{const o={};for(const k in r)o[JS[k]||k]=r[k]??'';return o};
const pose=(c,o)=>{const i=D[c].findIndex(x=>x.id===o.id);i<0?D[c].push(o):D[c][i]=o;later()};
const LIEN={biens:'bienId',clients:'clientId'};
const oter=(c,id)=>{D[c]=D[c].filter(x=>x.id!==id);const k=LIEN[c];if(k)for(const l of COLS)D[l]=D[l].map(x=>x[k]===id?{...x,[k]:''}:x);if(c==='biens'||c==='employes')D.affectations=D.affectations.filter(a=>a[c==='biens'?'bienId':'employeId']&&a.employeId!==id);later()};
const bon=({data,error})=>{if(error)throw error;return data};
store={
  async set(c,id,d){const o=lire(bon(await sb.from(c).upsert(vers(c,id?{...d,id}:d)).select().single()));pose(c,o);return o.id},
  async up(c,id,d){pose(c,lire(bon(await sb.from(c).update(vers(c,d)).eq('id',id).select().single())))},
  async del(c,id){bon(await sb.from(c).delete().eq('id',id));oter(c,id)},
  async cfg(d){R={...DEF,...lire(bon(await sb.from('reglages').update(vers('reglages',d)).eq('id','agence').select().single()))};later()}};
const up=async(c,id,d,msg)=>{try{await store.up(c,id,d);if(msg)toast(msg)}catch(e){toast(why(e))}};
const strip=o=>{const {id,...d}=o;return d};

/* ---------- Formulaires ---------- */
const bopt=()=>[['','Aucun'],...D.biens.map(b=>[b.id,`${b.titre}, ${b.quartier||b.ville||''}`])],copt=()=>[['','Aucun'],...[...D.clients].sort((a,b)=>a.nom.localeCompare(b.nom)).map(c=>[c.id,c.nom])];
const SET=[['nom',"Nom de l'agence",'text',1],['responsable','Responsable','text'],['email','Email','email'],['tel','Téléphone','tel'],['ville','Ville','text'],['taux','Commission sur vente (%)','number'],['objectif','Objectif mensuel de commissions (FCFA)','money',0,0,1]];
const FORMS={
biens:['bien',()=>[['#','Le bien'],['titre','Titre','text',1,0,1],['type','Type','sel',0,TYPES],['operation','Opération','sel',0,['Vente','Location']],['prix','Prix ou loyer mensuel (FCFA)','money',1],['etat','État','sel',1,[['','Choisir'],...ETATS]],['proprietaireId','Propriétaire','cli',1,'proprietaire',1],['mandat','Mandat','sel',0,['Simple','Exclusif']],['statut','Statut','sel',0,STAT],
  ['#','Dimensions'],['surface','Surface (m²)','number',1],['pieces','Nombre de pièces','number'],['longueur','Longueur (m)','number'],['largeur','Largeur (m)','number'],['chambres','Dont chambres','number'],['logements','Nombre de logements','number'],
  ['#','Adresse'],['numero','Numéro','text',0,'370'],['rue','Rue','text',1,'Albert BASSANDZA'],['reference','Référence','text',0,'Dans la ruelle de COGEMO',1],['quartier','Quartier','text',1,'Centre-ville'],['arrondissement','Arrondissement','choix',1,ARR],['ville','Ville','choix',1,['Brazzaville','Pointe-Noire','Kintélé','Dolisie','Oyo','Ouesso']],
  ['#','Présentation'],['photo','Photo','photo',0,0,1],['description','Description','area',1,0,1]],()=>({type:'Villa',operation:'Location',statut:'Disponible',ville:R.ville,mandat:'Simple'})],
clients:['client',()=>[['nom','Nom ou société','text',1,0,1],['profil','Profil','profil',0,0,1],['tel','Téléphone (avec +242)','tel'],['email','Email','email'],['adresse','Adresse','text',0,0,1],['etape','Étape','sel',0,[...ETAPES,'Perdu']],['budget','Budget (FCFA)','money'],['agent','Agent','agent'],['recherche','Recherche','text'],['bienId','Bien qui intéresse','sel',0,bopt(),1],['notes','Notes','area',0,0,1]],()=>({etape:'Contact',agent:ME.nom})],
locations:['location',()=>[['bienId','Bien','sel',1,[['','Choisir un bien'],...D.biens.filter(b=>b.statut!=='Vendu').map(b=>[b.id,`${b.titre}, ${b.quartier||b.ville||''}`])],1],['lot','Logement occupé','text',0,'Appartement A2, 1er étage',1],['clientId','Locataire','cli',1,'locataire',1],['loyer','Loyer mensuel (FCFA)','money',1],['caution','Caution (FCFA)','money'],['debut',"Date d'entrée",'date',1],['fin','Date de sortie','date'],['commission',"Commission de l'agence (FCFA)",'money'],['agent','Agent','agent'],['notes','Notes','area',0,0,1]],()=>({debut:today(),agent:ME.nom})],
employes:['employé',()=>[['nom','Nom','text',1,0,1],['fonction','Fonction','choix',1,FONCTIONS],['statut','Statut','sel',0,['Actif','Inactif']],['tel','Téléphone (avec +242)','tel'],['email','Email','email'],['embauche',"Date d'embauche",'date'],['notes','Notes','area',0,0,1]],()=>({fonction:'Agent immobilier',statut:'Actif'})],
visites:['rendez-vous',()=>[['nature','Nature','sel',0,['Visite','Signature','Mandat','Portes ouvertes']],['statut','Statut','sel',0,['À confirmer','Confirmée','Effectuée','Annulée']],['date','Date','date',1],['heure','Heure','time',1],['bienId','Bien','sel',0,bopt(),1],['clientId','Client','sel',0,copt()],['agent','Agent','agent'],['notes','Notes','area',0,0,1]],()=>({nature:'Visite',statut:'À confirmer',date:addDays(today(),1),heure:'10:00',agent:ME.nom})],
ventes:['transaction',()=>[['bienId','Bien du catalogue','sel',0,bopt(),1],['libelle','Libellé','text',1],['quartier','Quartier','text'],['operation','Opération','sel',0,['Vente','Location']],['date','Date de signature','date',1],['montant','Prix ou loyer mensuel (FCFA)','money',1],['commission','Commission (FCFA)','money',1],['clientId','Client','sel',0,copt()],['agent','Agent','agent']],()=>({operation:'Vente',date:today(),agent:ME.nom})],
messages:['échange',()=>[['clientId','Client','sel',0,copt()],['canal','Canal','sel',0,['WhatsApp','Appel','SMS','Email','En agence']],['sens','Sens','sel',0,['Reçu','Envoyé']],['texte','Résumé','area',1,0,1]],()=>({canal:'WhatsApp',sens:'Reçu'})]};
const money=v=>digits(v)?nf.format(+digits(v)):'';
function fields(list,d,p){return `<div class="form">${list.map(([k,l,t,req,o,full])=>{if(k==='#')return `<h3 class="full">${l}</h3>`;const id=p+k,v=d[k]??'',a=`id="${id}" name="${k}" ${req?'required':''}`;
  if(t==='profil')return `<fieldset class="full"><legend>${l}</legend>${[['proprietaire','Propriétaire'],['locataire','Locataire'],['prospect','Prospect']].map(([n,x])=>`<label><input type="checkbox" name="${n}" ${(n==='proprietaire'&&d.id?estProp(d):n==='locataire'&&d.id?estLoc(d):d[n])?'checked':''}>${x}</label>`).join('')}</fieldset>`;
  if(t==='cli')return `<div class="full cli"><label for="${id}">${l}<select ${a} data-cli><option value="">Choisir</option>${[...D.clients].sort((x,y)=>(o==='proprietaire'?estProp(y)-estProp(x):estLoc(y)-estLoc(x))||x.nom.localeCompare(y.nom,'fr')).map(x=>`<option value="${esc(x.id)}" ${x.id===v?'selected':''}>${esc(x.nom)}</option>`).join('')}<option value="+">+ Nouveau ${l.toLowerCase()}</option></select></label><div class="nouv" hidden><label for="${id}-n">Nom<input id="${id}-n" name="${k}_nom" maxlength="120"></label><label for="${id}-t">Téléphone<input id="${id}-t" name="${k}_tel" type="tel"></label></div></div>`;
  const c=t==='choix'?`<input ${a} list="${id}-l" value="${esc(v)}"><datalist id="${id}-l">${o.map(x=>`<option value="${esc(x)}">`).join('')}</datalist>`:t==='sel'?`<select ${a}>${o.map(x=>{const [val,txt]=Array.isArray(x)?x:[x,x];return `<option value="${esc(val)}" ${val===v?'selected':''}>${esc(txt)}</option>`}).join('')}</select>`:t==='area'?`<textarea ${a}>${esc(v)}</textarea>`:t==='money'?`<input ${a} inputmode="numeric" data-money value="${esc(money(v))}">`:t==='agent'?`<input ${a} list="ags" value="${esc(v)}"><datalist id="ags">${agents().map(x=>`<option value="${esc(x)}">`).join('')}</datalist>`:t==='photo'?`<span class="up"><span class="ap" id="ap">${src(d)?`<img src="${src(d)}" alt="">`:`<span class="nop">${ic('biens')}</span>`}</span><span><b>${src(d)?'Remplacer la photo':'Choisir une photo'}</b><small>JPEG ou PNG, réduite avant envoi.</small></span><input id="${id}" type="file" accept="image/*" data-photo></span>`:`<input ${a} type="${t}" ${t==='number'?'min="0" step="any"':''} value="${esc(v)}" ${t==='text'&&o?`placeholder="${esc(o)}"`:''}>`;
  return `<label class="${full?'full':''}" for="${id}">${l}${c}</label>`}).join('')}</div>`}
const read=(f,list)=>{const o={};for(const [k,,t] of list){if(t==='profil'){for(const n of['proprietaire','locataire','prospect'])o[n]=f.elements[n].checked;continue}const e=f.elements[k];if(!e)continue;o[k]=t==='money'?+digits(e.value):t==='number'?(e.value===''?'':+e.value):e.value.trim()}return o};
// Montre seulement les champs utiles au type de bien ou au profil choisi
function adapte(){
  const f=$('ef');if(!f||!cur)return;const montre=(k,v,req)=>{const e=f.elements[k];if(!e)return;e.closest('label').hidden=!v;if(req!==undefined)e.required=v&&req;if(!v&&e.value&&['lot','logements','pieces','chambres'].includes(k))e.value=''};
  if(cur.col==='biens'){const t=f.elements.type.value,m=multi({type:t});montre('logements',m);montre('pieces',t!=='Parcelle',true);montre('chambres',!['Parcelle','Bureau','Boutique'].includes(t))}
  if(cur.col==='locations'){montre('lot',multi(bien(f.elements.bienId.value)),true);montre('commission',!cur.id)}
  if(cur.col==='clients')for(const k of['etape','budget','agent','recherche','bienId'])montre(k,f.elements.prospect.checked);
  f.querySelectorAll('.cli').forEach(c=>{const n=c.querySelector('select').value==='+',x=c.querySelector('.nouv');x.hidden=!n;x.querySelector('input').required=n});
}
function open(col,id,preset){
  if(!ready)return toast('Vos données se chargent encore.');
  const [nom,fl,def]=FORMS[col],old=id?by(col,id):null;if(id&&!old)return;const fem=nom==='transaction'||nom==='location';
  cur={col,id,list:fl()};const d={...(old||def()),...preset};
  $('dlg').innerHTML=`<form novalidate id="ef"><div class="dh row sp"><h2 id="dt">${old?'Modifier':fem?'Nouvelle':/^[éeaiou]/.test(nom)?'Nouvel':'Nouveau'} ${old?(fem?'la ':/^[éeaiou]/.test(nom)?"l'":'le '):''}${nom}</h2><button type="button" class="ico" data-act="close" aria-label="Fermer">${ic('x')}</button></div>${fields(cur.list,d,'f-')}<p class="err" id="ferr" role="alert" hidden></p><div class="df">${old?'<button type="button" class="btn del" data-act="del">Supprimer</button>':''}<button class="btn go">Enregistrer</button></div></form>`;
  $('dlg').className='';adapte();if(!$('dlg').open)$('dlg').showModal();if(!old&&matchMedia('(pointer:fine)').matches)$('dlg').querySelector('input,select')?.focus();
}
const close=()=>{$('dlg').close();cur=null};
const ferr=t=>{const e=$('ferr');if(e){e.textContent=t;e.hidden=!t}};
async function shrink(f){const b=await createImageBitmap(f),s=Math.min(1,1600/Math.max(b.width,b.height)),c=document.createElement('canvas');c.width=b.width*s;c.height=b.height*s;c.getContext('2d').drawImage(b,0,0,c.width,c.height);return new Promise((r,j)=>c.toBlob(x=>x?r(x):j(),'image/jpeg',.84))}
async function submit(f){
  const {col,id,list}=cur,bad=[...f.elements].find(e=>!e.checkValidity());
  if(bad){ferr(`Complétez le champ « ${bad.labels[0].firstChild.textContent.trim()} ».`);return bad.focus()}
  const d=read(f,list),old=id?strip(by(col,id)||{}):{},b=f.querySelector('.go');b.disabled=true;b.textContent='Enregistrement…';ferr('');
  try{
    const file=f.querySelector('[data-photo]')?.files[0];
    if(file){let blob;try{blob=await shrink(file)}catch{throw{txt:"Cette image n'a pas pu être lue. Essayez un fichier JPEG ou PNG."}}try{const n=crypto.randomUUID()+'.jpg',{error}=await sb.storage.from('photos').upload(n,blob,{contentType:'image/jpeg',cacheControl:'31536000'});if(error)throw error;d.photo=n}catch(e){throw{txt:"La photo n'a pas pu être envoyée. "+(e?.message||'')}}}
    for(const [k,,t,,r] of list)if(t==='cli'&&d[k]==='+'){const n=await store.set('clients',null,{nom:f.elements[k+'_nom'].value.trim(),tel:f.elements[k+'_tel'].value.trim(),[r]:true,cree:stamp()});f.elements[k].add(new Option(cnom(n),n),1);f.elements[k].value=d[k]=n;adapte()}
    const o={...old,...d};if(!id){o.cree=stamp();if(col==='messages'){o.date=stamp();o.traite=o.sens==='Envoyé'}}
    await store.set(col,id,o);
    if(col==='ventes'&&!id){
      if(o.bienId&&bien(o.bienId)&&o.operation==='Vente')await store.up('biens',o.bienId,{statut:'Vendu'});
      if(o.clientId&&client(o.clientId))await store.up('clients',o.clientId,{etape:'Signé'});}
    if(col==='visites'&&o.statut==='Effectuée')await advance(o);
    let suite='';
    if(col==='locations'&&!id)try{const b=bien(o.bienId),c=client(o.clientId);
      if(o.commission)await store.set('ventes',null,{libelle:[b.titre,o.lot].filter(Boolean).join(', '),quartier:b.quartier,operation:'Location',date:o.debut,montant:o.loyer,commission:o.commission,bienId:b.id,clientId:c.id,agent:o.agent,cree:stamp()});
      if(c.prospect&&c.etape!=='Signé')await store.up('clients',c.id,{etape:'Signé'});
    }catch{suite=', mais la commission reste à ajouter dans Ventes'}
    close();toast(({locations:'Location enregistrée',employes:'Employé enregistré',ventes:'Transaction enregistrée',clients:'Client enregistré',biens:'Bien enregistré',visites:'Rendez-vous enregistré',messages:'Échange enregistré'}[col])+suite);
  }catch(e){b.disabled=false;b.textContent='Enregistrer';ferr(e?.txt||why(e))}
}
const advance=async v=>{const c=client(v.clientId);if(c?.etape==='Contact')await store.up('clients',c.id,{etape:'Visite'})};
const annonce=b=>[`${b.titre} – ${b.operation==='Location'?'à louer':'à vendre'}`,lieu(b),[+b.surface&&nf.format(b.surface)+' m²',+b.pieces&&pl(+b.pieces,'pièce'),+b.chambres&&pl(+b.chambres,'chambre')].filter(Boolean).join(' · '),'Prix : '+prix(b),b.description&&'\n'+b.description,`\n${R.nom}${R.tel?' – '+R.tel:''}`].filter(Boolean).join('\n');

/* ---------- Actions ---------- */
const A={
new:e=>{const {pre,prop,cli}=e.dataset;open(e.dataset.col,null,{...(pre&&{[pre]:true}),...(prop&&{proprietaireId:prop}),...(cli&&{clientId:cli}),...(e.dataset.col==='clients'&&!pre&&{prospect:true})})},edit:e=>open(e.dataset.col,e.dataset.id),close,
cat(e){etatListe('biens').f={type:e.dataset.v}},
tri(e){const L=etatListe(e.closest('.lst').dataset.l),k=e.dataset.v,th=e.closest('th').getAttribute('aria-sort');L.tri=[k,th==='ascending'?-1:1];draw()},
suite(e){etatListe(e.closest('.lst').dataset.l).n+=50;draw()},
deselect(e){etatListe(e.closest('.lst').dataset.l).sel.clear();draw()},
exporter(e){const k=e.closest('.lst').dataset.l,{l,cols}=VUES[k],S=etatListe(k).sel,rows=S.size?l.filter(r=>S.has(r.id)):l,cs=cols.filter(c=>c.v),q=v=>{let s=String(v??'');if(typeof v==='string'&&/^[=+\-@\t]/.test(s))s="'"+s;return '"'+s.replace(/"/g,'""')+'"'};
  telecharge(new Blob(['\ufeff'+[cs.map(c=>q(c.l)).join(';'),...rows.map(r=>cs.map(c=>q((c.x||c.v)(r))).join(';'))].join('\r\n')],{type:'text/csv'}),`nby-immo-${k}.csv`);toast(`${pl(rows.length,'ligne exportée','lignes exportées')}`)},
async affecter(b,e){await store.set('affectations',null,{bienId:b,employeId:e,cree:stamp()})},
async attribuer(e){const a=$('aff').value;e.disabled=true;try{await A.affecter(e.dataset.b,a);toast(`${by('employes',a).nom} est affecté à ce bien`)}catch(x){toast(why(x))}later()},
async affgroupe(e){const a=$('grp').value;if(!a)return $('grp').focus();e.disabled=true;const l=[...etatListe('biens').sel].filter(i=>!D.affectations.some(x=>x.bienId===i&&x.employeId===a));try{for(const i of l)await A.affecter(i,a);etatListe('biens').sel.clear();toast(`${by('employes',a).nom} : ${pl(l.length,'bien affecté','biens affectés')}`)}catch(x){toast(why(x))}later()},
async revoquer(e){const a=D.affectations.find(x=>x.bienId===e.dataset.b&&x.employeId===e.dataset.e);if(!a)return;e.disabled=true;const n=by('employes',a.employeId).nom;try{await store.del('affectations',a.id);toast(`${n} n'est plus affecté`,()=>A.affecter(a.bienId,a.employeId).catch(x=>toast(why(x))))}catch(x){toast(why(x));later()}},
louer(e){const b=bien(e.dataset.id);open('locations',null,{bienId:b.id,...(multi(b)?{}:{loyer:b.operation==='Location'?b.prix:''})})},
async telecharger(e){const d=by('documents',e.dataset.id);e.disabled=true;try{telecharge(bon(await sb.storage.from('documents').download(d.fichier)),d.nom)}catch{toast("Ce document n'a pas pu être ouvert.")}e.disabled=false},
async supdoc(e){if(!e.dataset.sure){e.dataset.sure=1;e.textContent='Confirmer';return}const d=by('documents',e.dataset.id);e.disabled=true;try{await store.del('documents',d.id);await sb.storage.from('documents').remove([d.fichier]);toast('Document supprimé')}catch(x){toast(why(x));later()}},
compte(){$('dlg').className='';$('dlg').innerHTML=`<form id="eqf" novalidate><div class="dh row sp"><h2 id="dt">Nouvel utilisateur</h2><button type="button" class="ico" data-act="close" aria-label="Fermer">${ic('x')}</button></div><div class="form"><label class="full" for="eq-nom">Nom<input id="eq-nom" name="nom" required maxlength="80"></label><label class="full" for="eq-email">Email<input id="eq-email" name="email" type="email" required></label><label class="full" for="eq-role">Rôle<select id="eq-role" name="role"><option value="agent">Agent</option><option value="gestionnaire">Gestionnaire d'agence</option></select><small>Le gestionnaire peut attribuer et révoquer les agents, et gérer les employés.</small></label></div><p class="err" id="ferr" role="alert" hidden></p><div class="df"><button class="btn go">Créer le compte</button></div></form>`;$('dlg').showModal()},
jour(e){F.jour=F.jour===e.dataset.v&&view==='visites'?'':e.dataset.v;if(view==='visites')draw();else{const j=F.jour;location.hash='#visites';F.jour=j}},
theme(e){const v=e.dataset.v;document.documentElement.dataset.theme=v;try{localStorage.setItem('nby-theme',v)}catch{}document.querySelectorAll('[data-act=theme]').forEach(b=>b.setAttribute('aria-pressed',b===e))},
plus(){const hot=attente();$('dlg').className='menu';$('dlg').innerHTML=`<div class="dh row sp"><h2 id="dt">Menu</h2><button type="button" class="ico" data-act="close" aria-label="Fermer">${ic('x')}</button></div><nav class="plus">${['locations','messages','analytique','equipe','parametres'].map(k=>`<a href="#${k}" ${k===view?'aria-current="page" data-act="close"':''}>${ic(k)}${VIEWS.find(v=>v[0]===k)[1]}${k==='messages'&&hot?`<b>${hot}</b>`:''}</a>`).join('')}<button data-act="sortir">${ic('sortir')}Se déconnecter</button></nav>`;$('dlg').showModal()},
planifier(e){open('visites',null,{bienId:e.dataset.id})},
conclure(e){open('ventes',null,vfrom(bien(e.dataset.id)))},
voir(e){const i=$('l-mdp'),v=i.type==='password';i.type=v?'text':'password';e.setAttribute('aria-label',v?'Masquer le mot de passe':'Afficher le mot de passe');e.setAttribute('aria-pressed',v)},
flt(e){F[e.dataset.k]=e.dataset.k==='per'?+e.dataset.v:e.dataset.v;draw()},
async del(e){const {col,id}=cur,o=strip(by(col,id));e.disabled=true;const lk=LIEN[col]||'',liens=lk?COLS.flatMap(c=>c==='affectations'?[]:D[c].filter(x=>x[lk]===id).map(x=>[c,x.id])):[],aff=D.affectations.filter(a=>(col==='biens'&&a.bienId===id)||(col==='employes'&&a.employeId===id));
  try{await store.del(col,id);if(SEL===id)location.hash='#'+view;close();toast('Fiche supprimée',async()=>{try{await store.set(col,id,o);for(const [c,i] of liens)await store.up(c,i,{[lk]:id});if(gestion())for(const a of aff)await A.affecter(a.bienId,a.employeId)}catch(x){toast(why(x))}})}catch(x){e.disabled=false;ferr(why(x))}},
async vst(e){e.disabled=true;const v=by('visites',e.dataset.id);await up('visites',v.id,{statut:e.dataset.v},'Rendez-vous : '+e.dataset.v.toLowerCase());if(e.dataset.v==='Effectuée')advance(v).catch(()=>{});later()},
etape(e){const c=client(e.dataset.id);e.disabled=true;const p=c.etape,n=ETAPES[ETAPES.indexOf(p)+1];store.up('clients',c.id,{etape:n}).then(()=>toast(`${c.nom} : étape ${n.toLowerCase()}`,()=>up('clients',c.id,{etape:p}))).catch(x=>{toast(why(x));later()})},
vendre(e){const c=client(e.dataset.id),b=bien(c.bienId);if(b?.operation==='Location')return open('locations',null,{bienId:b.id,clientId:c.id,agent:c.agent,loyer:multi(b)?'':b.prix});open('ventes',null,{clientId:c.id,agent:c.agent,...(b?vfrom(b):{})})},
traite(e){e.disabled=true;const m=by('messages',e.dataset.id);up('messages',m.id,{traite:!m.traite})},
annonce(e){const t=annonce(bien(e.dataset.id));$('dlg').className='menu';$('dlg').innerHTML=`<div class="dh row sp"><h2 id="dt">Partager l'annonce</h2><button type="button" class="ico" data-act="close" aria-label="Fermer">${ic('x')}</button></div><pre id="acc">${esc(t)}</pre><div class="df"><button class="btn grow" data-act="copier" data-msg="Annonce copiée">${ic('copie')}Copier</button><a class="btn go grow" href="https://wa.me/?text=${encodeURIComponent(t)}" target="_blank" rel="noopener">WhatsApp</a></div>`;$('dlg').showModal()},
async wipe(e){if(!e.dataset.sure){e.dataset.sure=1;e.textContent='Confirmer : effacer définitivement';return}e.disabled=true;try{for(const c of['messages','documents','locations','ventes','visites','affectations','biens','clients','employes']){bon(await sb.from(c).delete().eq('demo',true));D[c].filter(x=>x.demo).forEach(x=>oter(c,x.id))}toast('Exemples effacés')}catch(x){toast(why(x))}later()},
recharger(){location.reload()},
async sortir(){await sb.auth.signOut({scope:'local'});location.reload()},
async retirer(e){const m=EQ.find(x=>x.user_id===e.dataset.id);if(!e.dataset.sure){e.dataset.sure=1;e.textContent='Confirmer le retrait';return}e.disabled=true;try{await equipe({action:'retirer',id:m.user_id});await chargeEquipe();toast(`${m.nom} n'a plus accès`);draw()}catch(x){e.disabled=false;toast(x.message)}},
async mdpagent(e){const m=EQ.find(x=>x.user_id===e.dataset.id);if(!e.dataset.sure){e.dataset.sure=1;e.textContent='Confirmer le changement';return}e.disabled=true;try{acces(m,(await equipe({action:'reinitialiser',id:m.user_id})).motdepasse)}catch(x){toast(x.message)}draw()},
async copier(e){try{await navigator.clipboard.writeText($('acc').textContent);$('dlg').close();toast(e.dataset.msg)}catch{toast('Sélectionnez le texte pour le copier.')}}
};
const telecharge=(b,n)=>{const a=document.createElement('a');a.href=URL.createObjectURL(b);a.download=n;a.click();setTimeout(()=>URL.revokeObjectURL(a.href),1000)};
const vfrom=b=>({bienId:b.id,libelle:b.titre,quartier:b.quartier,operation:b.operation,montant:b.prix,commission:Math.round(comm(b))});
document.addEventListener('click',e=>{const a=e.target.closest('[data-act]');if(a)return A[a.dataset.act]?.(a);
  const m=e.target.closest('.colm');document.querySelectorAll('.colm[open]').forEach(d=>{if(d!==m){d.open=false;etatListe(d.closest('.lst').dataset.l).menu=false}});
  if(!e.target.closest('a,button,input,select,label,summary')&&!String(getSelection()))e.target.closest('[data-ligne]')?.querySelector('.pr')?.click()});
document.addEventListener('toggle',e=>{if(e.target.matches?.('.colm'))etatListe(e.target.closest('.lst').dataset.l).menu=e.target.open},true);
document.addEventListener('keydown',e=>{if(e.key==='Escape'){const d=document.querySelector('.colm[open]');if(d){d.open=false;d.querySelector('summary').focus()}}});
const equipe=async body=>{const {data,error}=await sb.functions.invoke('equipe',{body});if(error){let t;try{t=(await error.context.json()).erreur}catch{}throw Error(t||'Connexion impossible. Réessayez.')}return data};
const chargeEquipe=async()=>{EQ=bon(await sb.from('membres').select().order('cree'))};
const acces=(m,p)=>{$('dlg').className='menu';$('dlg').innerHTML=`<div class="dh row sp"><h2 id="dt">Accès de ${esc(m.nom)}</h2><button type="button" class="ico" data-act="close" aria-label="Fermer">${ic('x')}</button></div><p style="padding:0 26px 16px">Transmettez ces informations à votre agent. Le mot de passe ne sera plus affiché ; il pourra le changer dans Paramètres.</p><pre id="acc">${esc(`${location.origin}\nEmail : ${m.email}\nMot de passe : ${p}`)}</pre><div class="df"><button class="btn go" data-act="copier" data-msg="Accès copiés">${ic('copie')}Copier</button></div>`;if(!$('dlg').open)$('dlg').showModal()};
document.addEventListener('submit',async e=>{e.preventDefault();if(e.target.id==='ef')submit(e.target);
  if(e.target.id==='eqf'){const f=e.target,b=f.querySelector('.go'),m={nom:f.elements.nom.value.trim(),email:f.elements.email.value.trim(),role:f.elements.role.value};if(!f.checkValidity())return ferr('Indiquez un nom et un email valide.');b.disabled=true;ferr('');try{const {motdepasse}=await equipe({action:'ajouter',...m});await chargeEquipe();D.employes=await tout('employes');F.eq='utilisateurs';draw();acces(m,motdepasse)}catch(x){b.disabled=false;ferr(x.message)}}
  if(e.target.id==='mdpf'){const b=e.target.querySelector('.go');b.disabled=true;const {error}=await sb.auth.updateUser({password:$('mdp').value});b.disabled=false;if(error)toast(error.code==='same_password'?'Choisissez un mot de passe différent.':"Le mot de passe n'a pas pu être changé. Reconnectez-vous puis réessayez.");else{$('mdp').value='';dirty=false;toast('Mot de passe changé')}}
  if(e.target.id==='logf')connexion(e.target);
  if(e.target.id==='setf'){const b=e.target.querySelector('.go');b.disabled=true;store.cfg({...R,...read(e.target,SET)}).then(()=>{dirty=false;toast('Paramètres enregistrés');later()}).catch(x=>{toast(why(x));b.disabled=false})}});
document.addEventListener('input',e=>{const t=e.target;
  if(t.id==='q'){if((SEL||['accueil','parametres'].includes(view))&&t.value){const v=t.value;if(!SEL){view='biens';etatListe('biens').f={}}SEL=null;dirty=false;history.replaceState(null,'','#'+view);t.value=v}draw();return}
  if(t.closest('#setf,#mdpf'))dirty=true;
  if('money' in t.dataset){const p=digits(t.value.slice(0,t.selectionStart)).length;t.value=money(t.value);let i=0,n=0;while(n<p&&i<t.value.length)if(/\d/.test(t.value[i++]))n++;t.setSelectionRange(i,i);
    if(t.id==='f-montant'){const o=$('f-operation').value;$('f-commission').value=money(Math.round(comm({operation:o,prix:+digits(t.value)})))}}});
document.addEventListener('change',e=>{const t=e.target;
  if(t.dataset.statut)up('biens',t.dataset.statut,{statut:t.value},'Statut : '+t.value.toLowerCase());
  if('photo' in t.dataset&&t.files[0]){const i=new Image;i.onload=()=>URL.revokeObjectURL(i.src);i.alt='';i.src=URL.createObjectURL(t.files[0]);$('ap').replaceChildren(i)}
  if(t.closest('#ef')&&(t.matches('select')||t.type==='checkbox')){adapte();if('cli' in t.dataset&&t.value==='+')t.closest('.cli').querySelector('input').focus()}
  if(cur?.col==='locations'&&!cur.id&&t.id==='f-bienId'){const b=bien(t.value);$('f-loyer').value=b&&!multi(b)&&b.operation==='Location'?money(b.prix):''}
  const lst=t.closest('.lst');if(lst){const k=lst.dataset.l,L=etatListe(k),d=t.dataset;
    if(d.lf)L.f[d.lf]=t.value;else if(d.li)L.sel[t.checked?'add':'delete'](d.li);else if('tous' in d)VUES[k].l.forEach(r=>L.sel[t.checked?'add':'delete'](r.id));
    else if(d.lk){L.cache[t.checked?'delete':'add'](d.lk);L.voir[t.checked?'add':'delete'](d.lk);try{localStorage.setItem('nby-col-'+k,JSON.stringify([...L.cache]))}catch{}}
    if(d.lf||d.li||d.lk||'tous' in d)return draw()}
  if(t.dataset.role)changeRole(t);
  if(t.dataset.doc&&t.files[0])envoiDoc(t);
  if(cur?.col==='ventes'&&t.id==='f-bienId'&&bien(t.value)){const v=vfrom(bien(t.value));for(const k of['libelle','quartier','operation'])$('f-'+k).value=v[k]??'';for(const k of['montant','commission'])$('f-'+k).value=money(v[k])}
  if(cur?.col==='ventes'&&t.id==='f-operation')$('f-commission').value=money(Math.round(comm({operation:t.value,prix:+digits($('f-montant').value)})))});
async function changeRole(t){const m=EQ.find(x=>x.user_id===t.dataset.role);t.disabled=true;try{await equipe({action:'role',id:m.user_id,role:t.value});await chargeEquipe();toast(`${m.nom} : ${ROLES[t.value].toLowerCase()}`)}catch(x){toast(x.message)}draw()}
async function envoiDoc(t){
  const f=t.files[0],ext=(f.name.split('.').pop()||'').toLowerCase(),MIME={pdf:'application/pdf',jpg:'image/jpeg',jpeg:'image/jpeg',png:'image/png',webp:'image/webp',doc:'application/msword',docx:'application/vnd.openxmlformats-officedocument.wordprocessingml.document'}[ext],nature=$('dnat').value,bienId=t.dataset.doc;
  if(!MIME)return toast('Choisissez un fichier PDF, Word ou image.');if(f.size>15728640)return toast('Ce fichier dépasse 15 Mo.');
  t.disabled=true;toast('Envoi du document…');const fichier=crypto.randomUUID()+'.'+ext,st=sb.storage.from('documents');
  try{const {error}=await st.upload(fichier,new Blob([f],{type:MIME}),{contentType:MIME});if(error)throw error;
    try{await store.set('documents',null,{bienId,nature,nom:f.name.slice(0,160),fichier,taille:f.size,cree:stamp()})}catch(x){await st.remove([fichier]);throw x}toast('Document ajouté')}
  catch{toast("Le document n'a pas pu être envoyé. Réessayez.")}later()}
$('dlg').addEventListener('close',()=>cur=null);
$('dlg').addEventListener('click',e=>{if(e.target===$('dlg')&&!cur)$('dlg').close()});
const tip=e=>{const t=e.target.closest?.('[data-tip]'),p=$('tip');if(!t)return p.hidden=true;p.textContent=t.dataset.tip;p.hidden=false;const r=t.getBoundingClientRect(),x=e.clientX||r.left+r.width/2,y=e.clientY||r.top;p.style.left=Math.max(8,Math.min(innerWidth-p.offsetWidth-8,x-p.offsetWidth/2))+'px';p.style.top=Math.max(8,y-p.offsetHeight-14)+'px'};
document.addEventListener('pointermove',tip);document.addEventListener('focusin',tip);document.addEventListener('pointerleave',()=>$('tip').hidden=true);
addEventListener('hashchange',route);

/* ---------- Connexion et démarrage ---------- */
const activation=()=>location.hash==='#activation';
function ecran(){
  const n=activation(),ch=(i,l,t,ac,x='')=>`<label for="${i}">${l}<input id="${i}" type="${t}" autocomplete="${ac}" required ${x}></label>`;
  $('login').innerHTML=`<div class="art"><img src="img/connexion.webp" alt=""><p>Toute l'agence au même endroit</p></div><form id="logf"><svg class="lg" role="img" aria-label="NBY Immobilier Conseils"><use href="#logo"/></svg><div class="ti"><h1>${n?"Activer l'agence":'Connexion'}</h1><p>${n?'Créez le compte du responsable avec votre code à usage unique.':"Connectez-vous à l'espace de gestion de l'agence."}</p></div>${n?ch('l-code',"Code d'activation",'text','off')+ch('l-nom','Votre nom','text','name','maxlength="80"'):''}${ch('l-email','Email','email','username')}<label for="l-mdp">Mot de passe<span class="mdp"><input id="l-mdp" type="password" autocomplete="${n?'new-password':'current-password'}" required ${n?'minlength="10"':''}><button type="button" class="ico" data-act="voir" aria-label="Afficher le mot de passe" aria-pressed="false">${ic('oeil')}</button></span></label><p class="err" id="lerr" role="alert" hidden></p><button class="btn go">${n?'Créer mon compte':'Se connecter'}</button><small>${n?'Dix caractères au minimum pour le mot de passe.':"Mot de passe oublié ? Demandez-en un nouveau au responsable de l'agence."}</small></form>`;
  $('boot').hidden=true;$('login').hidden=false;$('app').hidden=true;$('tabs').hidden=true;
}
async function connexion(f){
  const b=f.querySelector('.go'),t=b.textContent,err=x=>{$('lerr').textContent=x;$('lerr').hidden=!x;b.disabled=false;b.textContent=t},email=$('l-email').value.trim(),password=$('l-mdp').value;
  b.disabled=true;b.textContent='Un instant…';$('lerr').hidden=true;
  try{
    if($('l-code')){await equipe({action:'activer',code:$('l-code').value.trim().toUpperCase(),nom:$('l-nom').value.trim(),email,password});history.replaceState(null,'','#accueil')}
    const {error}=await sb.auth.signInWithPassword({email,password});
    if(error)return err(error.code==='invalid_credentials'?'Email ou mot de passe incorrect.':'Connexion impossible. Réessayez dans un instant.');
    await entrer();
  }catch(x){err(x.message||'Connexion impossible.')}
}
async function tout(t){let l=[];for(let i=0;;i+=1000){const p=bon(await sb.from(t).select().order('id').range(i,i+999));l=l.concat(p);if(p.length<1000)return l.map(lire)}}
async function charger(){const [r,...l]=await Promise.all([sb.from('reglages').select().eq('id','agence').single().then(bon),...COLS.map(tout),chargeEquipe()]);R={...DEF,...lire(r)};COLS.forEach((c,i)=>D[c]=l[i])}
async function entrer(){
  const {data:{session}}=await sb.auth.getSession();if(!session)return ecran();
  try{await chargeEquipe();ME=EQ.find(m=>m.user_id===session.user.id);
    if(!ME){await sb.auth.signOut({scope:'local'});ecran();$('lerr').textContent="Ce compte n'a pas accès à l'agence.";$('lerr').hidden=false;return}
    await charger();
  }catch(e){$('boot').hidden=true;$('login').hidden=false;$('app').hidden=true;$('tabs').hidden=true;$('login').innerHTML='<div class="empty"><h2>Données inaccessibles</h2><p>Vérifiez votre connexion, puis réessayez.</p><button class="btn go" data-act="recharger">Réessayer</button></div>';return}
  $('boot').hidden=true;$('login').hidden=true;$('login').innerHTML='';$('app').hidden=false;$('tabs').hidden=false;
  [view,SEL]=lireHash();ready=true;draw();direct();
}
let deja=false;
function direct(){
  const relire=()=>charger().then(()=>{note('');later()}).catch(()=>note('Connexion interrompue. Les données affichées peuvent dater.'));
  sb.channel('agence').on('postgres_changes',{event:'*',schema:'public'},p=>{
    if(p.table==='reglages'){if(p.new?.id){R={...DEF,...lire(p.new)};later()}}
    else if(COLS.includes(p.table))p.eventType==='DELETE'?oter(p.table,p.old.id):pose(p.table,lire(p.new));
  }).subscribe(s=>{if(s==='SUBSCRIBED'){if(deja)relire();deja=true}});
  let cache=0;document.addEventListener('visibilitychange',()=>{if(document.hidden)cache=Date.now();else if(Date.now()-cache>60000)relire()});
  addEventListener('offline',()=>note('Vous êtes hors connexion. Vos modifications ne seront pas enregistrées.'));addEventListener('online',relire);
}
sb.auth.onAuthStateChange(e=>{if(e==='SIGNED_OUT'&&ready)location.reload()});
addEventListener('hashchange',()=>{if(!ready)ecran()});
if(activation())ecran();else entrer();
}
