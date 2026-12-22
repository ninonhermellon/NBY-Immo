{
const $=i=>document.getElementById(i);
const esc=v=>String(v??'').replace(/[&<>"']/g,c=>'&#'+c.charCodeAt(0)+';');
const ic=n=>`<svg class="i" aria-hidden="true"><use href="#${n}"/></svg>`;

/* ---------- Icônes ---------- */
const ICONS={menu:'M4 7h16M4 12h16M4 17h16',loupe:'M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14M16 16l4.500 4.500',accueil:'M4 4h7v9H4zM13 4h7v5h-7zM13 12h7v8h-7zM4 16h7v4H4z',biens:'M3 11l9-7 9 7M5 10v10h14V10M10 20v-6h4v6',visites:'M4 6h16v14H4zM4 10h16M8 3v4M16 3v4M9 15l2 2 4-4',clients:'M9 5a3.500 3.500 0 1 0 0 7 3.500 3.500 0 0 0 0-7M3 20c0-4 2.500-6 6-6s6 2 6 6M16 5.500a3.500 3.500 0 0 1 0 6.500M17.500 14.500c2.300.7 3.500 2.500 3.500 5.500',messages:'M4 5h16v12H9l-5 4zM8 9.500h8M8 13h5',analytique:'M4 20h16M7 20v-7M12 20V5M17 20v-10',parametres:'M4 7h9M17 7h3M4 17h3M11 17h9M15 4.500v5M9 14.500v5',plus:'M12 5v14M5 12h14',x:'M6 6l12 12M18 6L6 18',fleche:'M5 12h14M13 6l6 6-6 6',cle:'M8 11a4.500 4.500 0 1 0 0 9 4.500 4.500 0 0 0 0-9M11.500 12.500L20 4M17 7l2.500 2.500',stylo:'M4 20l1-4L16 5l3 3L8 19zM13 20h7',copie:'M9 9h11v11H9zM5 15H4V4h11v1',tel:'M12 4v11M7 11l5 5 5-5M5 20h14',ok:'M5 12.500l4.500 4.500L19 7.500',sortir:'M10 4H5v16h5M14 8l4 4-4 4M18 12H9',
lit:'M3 18v-6a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2v6M3 16h18M6 10V7.500A1.500 1.500 0 0 1 7.500 6h9A1.500 1.500 0 0 1 18 7.500V10',cadre:'M9 4H4v5M20 9V4h-5M15 20h5v-5M4 15v5h5M9 9h6v6H9z',pin:'M12 21s-7-6-7-11.500a7 7 0 0 1 14 0C19 15 12 21 12 21M12 7a2.500 2.500 0 1 0 0 5 2.500 2.500 0 0 0 0-5',cloche:'M6 16v-5a6 6 0 0 1 12 0v5l1.500 2h-15zM10 21h4',appel:'M5 4h4l2 5-2.500 1.500a11 11 0 0 0 5 5L15 13l5 2v4a1 1 0 0 1-1 1C10.500 20 4 13.500 4 5a1 1 0 0 1 1-1',retour:'M15 5l-7 7 7 7',partage:'M12 15V4M8 8l4-4 4 4M5 12v8h14v-8',oeil:'M2.500 12S6 5.500 12 5.500 21.500 12 21.500 12 18 18.500 12 18.500 2.500 12 2.500 12M12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6',
immeuble:'M5 21V3h9v18M14 9h5v12M3 21h18M8 7h3M8 11h3M8 15h3',parcelle:'M3 17l6-3 12 3-9 4zM12 3a4 4 0 0 1 4 4c0 3-4 6.500-4 6.500S8 10 8 7a4 4 0 0 1 4-4',boutique:'M4 9l1.500-5h13L20 9M4 9a2.700 2.700 0 0 0 5.300 0 2.700 2.700 0 0 0 5.400 0A2.700 2.700 0 0 0 20 9M5 12v8h14v-8M10 20v-5h4v5'};
$('icons').innerHTML=Object.entries(ICONS).map(([k,d])=>`<symbol id="${k}" viewBox="0 0 24 24"><path d="${d}"/></symbol>`).join('');

/* ---------- Vocabulaire ---------- */
const TYPES=['Villa','Appartement','Terrain','Commercial'], TI={Villa:'biens',Appartement:'immeuble',Terrain:'parcelle',Commercial:'boutique'};
const PLUR={Villa:'Villas',Appartement:'Appartements',Terrain:'Terrains',Commercial:'Locaux commerciaux'};
const STAT=['Disponible','Réservé','Vendu','Loué'], ETAPES=['Contact','Visite','Offre','Signé'];
const VIEWS=[['accueil','Tableau de bord'],['biens','Biens immobiliers'],['visites','Visites et mandats'],['clients','Clients'],['messages','Messages'],['analytique','Ventes'],['parametres','Paramètres']];
const COLS=['biens','clients','visites','ventes','messages'];
const DEF={nom:'NBY Immo',responsable:'',email:'',tel:'',ville:'Brazzaville',taux:5,objectif:0,agents:''};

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
const D={biens:[],clients:[],visites:[],ventes:[],messages:[]};
let R={...DEF},view='accueil',SEL=null,F={jour:'',etape:'Contact',type:'Tous',op:'',stat:'actif',tri:'recent',vis:'avenir',msg:'traiter',per:6},ready=false,store=null,dirty=false,cur=null,ME=null,EQ=[];
const {url:URL_SB,cle:CLE}=window.NBY, sb=supabase.createClient(URL_SB,CLE), chef=()=>ME?.role==='responsable';
const by=(c,id)=>D[c].find(x=>x.id===id), bien=id=>by('biens',id), client=id=>by('clients',id);
const bnom=(id,alt)=>bien(id)?.titre||alt||'Bien non précisé', cnom=id=>client(id)?.nom||'Client non précisé';
const actif=b=>b.statut==='Disponible'||b.statut==='Réservé';
const prix=b=>fcfa(b.prix)+(b.operation==='Location'?' / mois':'');
const agents=()=>[...new Set([...EQ.map(m=>m.nom),...String(R.agents||'').split(',')].map(s=>String(s||'').trim()).filter(Boolean))];
const interet=b=>D.visites.filter(v=>v.bienId===b.id&&v.statut!=='Annulée').length+D.clients.filter(c=>c.bienId===b.id&&c.etape!=='Perdu').length;
const hit=(...v)=>{const q=norm($('q').value.trim());return !q||norm(v.join(' ')).includes(q)};

/* ---------- Images ---------- */
// Photos des fiches d'exemple seulement ; un vrai bien sans photo affiche une icône, jamais la photo d'un autre.
const DEMO=['b1','b2','b3','b4','b5','b6','b7','b8','b9'];
const src=b=>/^[\w.-]+$/.test(b?.photo||'')?`${URL_SB}/storage/v1/object/public/photos/${b.photo}`:b?.demo&&DEMO.includes(b.id)?`img/${b.id}.webp`:'';
const pic=(b,alt='')=>src(b)?`<img src="${src(b)}" alt="${esc(alt)}" ${alt?'':'loading="lazy"'}>`:`<span class="nop">${ic(b?TI[b.type]||'biens':'visites')}</span>`;

/* ---------- Vues ---------- */
const empty=(t,p,act,lab)=>`<div class="card empty"><h2>${t}</h2><p>${p}</p>${act?`<button class="btn go" data-act="new" data-col="${act}">${ic('plus')}${lab}</button>`:''}</div>`;
const head=(t,p,col,lab)=>`<div class="head"><div><h1>${t}</h1><p>${p}</p></div>${col?`<button class="btn go" data-act="new" data-col="${col}">${ic('plus')}${lab}</button>`:''}</div>`;
const chip=(k,v,l,i)=>`<button id="c-${k}-${norm(v).replace(/\W/g,'')}" data-act="flt" data-k="${k}" data-v="${esc(v)}" aria-pressed="${F[k]===v}">${i?ic(i):''}${l}</button>`;
const vtag=s=>`<span class="tag ${{'Confirmée':'ok','À confirmer':'g','Annulée':'b'}[s]||'x'}">${esc(s)}</span>`;
const stag=s=>`<span class="tag ${{Disponible:'ok','Réservé':'g'}[s]||'x'}">${esc(s)}</span>`;
const lieu=b=>[...new Set([b.quartier,b.ville].filter(Boolean))].join(', ');
const loc=b=>`<span class="loc">${ic('pin')}<span class="cut">${esc(lieu(b)||'Quartier à préciser')}</span></span>`;
const avenir=()=>D.visites.filter(v=>v.date>=today()&&v.statut!=='Annulée'&&v.statut!=='Effectuée').sort((a,b)=>(a.date+a.heure).localeCompare(b.date+b.heure));
const week=()=>`<div class="week" role="group" aria-label="Rendez-vous des sept prochains jours">${[...Array(7)].map((_,i)=>{const d=addDays(today(),i),n=avenir().filter(v=>v.date===d).length,t=`${jour(d)} : ${n?pl(n,'rendez-vous','rendez-vous'):'aucun rendez-vous'}`;return `<button id="j-${d}" data-act="jour" data-v="${d}" aria-pressed="${view==='visites'&&F.jour===d}" aria-label="${esc(t)}" class="${n?'on':''} ${i?'':'now'}" data-tip="${esc(t)}">${fd(d,{weekday:'short'}).slice(0,3)}<strong>${+d.slice(8)}</strong><i></i></button>`}).join('')}</div>`;
const rdv=v=>`<button class="ev" data-act="edit" data-col="visites" data-id="${esc(v.id)}"><span class="thumb">${pic(bien(v.bienId))}</span><span class="grow"><b class="cut">${esc(v.bienId?bnom(v.bienId):v.nature)}</b><small class="cut">${esc(jour(v.date))} à ${esc(v.heure)}</small><small class="cut">${esc([v.nature,v.clientId&&cnom(v.clientId)].filter(Boolean).join(' · '))}</small></span></button>`;
const carte=b=>`<a class="bien ${actif(b)?'':'off'}" href="#biens/${esc(b.id)}"><span class="pic">${pic(b)}${stag(b.statut)}</span><span class="bd"><span class="price num">${esc(prix(b))}</span><b class="cut">${esc(b.titre)}</b>${loc(b)}<span class="sp3">${+b.chambres?`<span>${ic('lit')}${pl(+b.chambres,'chambre')}</span>`:''}${+b.surface?`<span>${ic('cadre')}${nf.format(b.surface)} m²</span>`:''}</span></span></a>`;
const prenom=()=>ME.nom.replace(/^(M|Mme|Mlle)\.?\s/,'').split(/\s+/)[0];

const V={
accueil(){
  const salut=new Date().getHours()>=18?'Bonsoir':'Bonjour',date=cap(fd(today(),{weekday:'long',day:'numeric',month:'long'}));
  if(!COLS.some(c=>D[c].length))return `<section class="ban"><img src="img/agence.webp" alt=""><div><h1>Bienvenue ${esc(prenom())}</h1><p style="margin-top:8px">Ajoutez votre premier bien : le tableau de bord se remplit au fil de vos fiches, visites et ventes.</p><button class="btn" data-act="new" data-col="biens">${ic('plus')}Ajouter un bien</button></div></section>`;
  const m0=D.ventes.filter(v=>v.date?.startsWith(mkey())),m1=D.ventes.filter(v=>v.date?.startsWith(mkey(1))),c0=sum(m0,v=>v.commission),c1=sum(m1,v=>v.commission),pc=c1?(c0-c1)/c1*100:null,prev=fd(mkey(1)+'-01',{month:'long'}),obj=+R.objectif;
  const n=ETAPES.map((e,i)=>D.clients.filter(c=>i===0||ETAPES.indexOf(c.etape)>=i).length),mx=Math.max(1,n[0]);
  const act=D.biens.filter(actif),top=[...act].sort((x,y)=>interet(y)-interet(x)||y.prix-x.prix).slice(0,6),av=avenir(),ms=D.messages.filter(m=>!m.traite).sort((a,b)=>String(b.date).localeCompare(String(a.date)));
  return `<div class="head"><div><h1>${salut} ${esc(prenom())}</h1><p>${date}</p></div><button class="btn go" data-act="new" data-col="biens">${ic('plus')}Ajouter un bien</button></div>
  <div class="dash"><div class="stack">
  <section class="ban o1"><img src="img/agence.webp" alt=""><div><h2>Commissions de ${fd(today(),{month:'long'})}</h2><div class="big num">${fcfa(c0)}</div><p>${m0.length?pl(m0.length,'transaction conclue','transactions conclues'):'Aucune transaction ce mois-ci'}${pc===null?'':`, <b>${pc>=0?'+':'−'}${nf.format(Math.abs(Math.round(pc*10)/10))} %</b> par rapport à ${prev}`}</p>${obj?`<div class="bar" role="img" aria-label="${Math.round(c0/obj*100)} % de l'objectif"><i style="width:${Math.min(100,c0/obj*100)}%"></i></div><p><b>${Math.round(c0/obj*100)} %</b> de l'objectif de ${mio(obj)} M</p>`:''}<a class="btn" href="#analytique">Voir les ventes ${ic('fleche')}</a></div></section>
  <nav class="cats o2" aria-label="Biens actifs par type">${TYPES.map(t=>{const k=act.filter(b=>b.type===t).length;return `<a href="#biens" data-act="cat" data-v="${t}"><span>${ic(TI[t])}</span><span>${t==='Commercial'?'Locaux':PLUR[t]}<small>${pl(k,'actif')}</small></span></a>`}).join('')}</nav>
  <section class="o3"><div class="st"><h2>Biens les plus demandés</h2><a class="link" href="#biens">Tout voir ${ic('fleche')}</a></div>${top.length?`<div class="car" data-scr="car">${top.map(b=>`<a class="ph" href="#biens/${esc(b.id)}">${pic(b)}${stag(b.statut)}<div><b class="cut">${esc(b.titre)}</b><small>${ic('pin')}<span class="cut">${esc(lieu(b))}</span></small><span class="price num" style="color:#fff">${esc(prix(b))}</span></div></a>`).join('')}</div>`:'<div class="card m">Aucun bien disponible pour le moment.</div>'}</section>
  <section class="card o6"><h2>Parcours des clients</h2><small>Combien de contacts vont jusqu'à la signature</small><div class="fun">${ETAPES.map((e,i)=>`<div><small>${['Contacts','Visites','Offres','Signés'][i]}</small><strong>${n[i]}</strong><small>${i?`${Math.round(n[i]/mx*100)} % des contacts`:'au total'}</small><div class="t"><i style="width:${n[i]/mx*100}%"></i></div></div>`).join('')}</div></section>
  </div><div class="stack">
  <section class="card o4"><div class="st"><h2>Prochains rendez-vous</h2><a class="link" href="#visites">Agenda</a></div>${week()}${av.slice(0,4).map(rdv).join('')||'<p class="m">Rien de prévu.</p>'}<button class="btn full" style="margin-top:12px" data-act="new" data-col="visites">${ic('plus')}Planifier un rendez-vous</button></section>
  <section class="card o5"><div class="st"><h2>Messages à traiter</h2><a class="link" href="#messages">Tout voir</a></div>${ms.slice(0,3).map(m=>`<button class="ev" data-act="edit" data-col="messages" data-id="${esc(m.id)}"><span class="av">${ini(cnom(m.clientId))}</span><span class="grow"><b class="cut">${esc(cnom(m.clientId))}</b><small class="cut">${esc(m.texte)}</small></span></button>`).join('')||'<p class="m">Tout est traité.</p>'}</section>
  </div></div>`},

biens(){
  if(SEL)return fiche(bien(SEL));
  const l=D.biens.filter(b=>(F.type==='Tous'||b.type===F.type)&&(!F.op||b.operation===F.op)&&(F.stat==='tous'||(F.stat==='actif')===actif(b))&&hit(b.titre,b.quartier,b.ville,b.type,b.proprietaire));
  l.sort({recent:(a,b)=>String(b.cree).localeCompare(String(a.cree)),asc:(a,b)=>a.prix-b.prix,desc:(a,b)=>b.prix-a.prix,int:(a,b)=>interet(b)-interet(a)}[F.tri]);
  const opt=(k,o)=>`<select id="s-${k}" data-k="${k}" aria-label="${{op:'Vente ou location',stat:'Statut',tri:'Trier'}[k]}">${o.map(([v,t])=>`<option value="${v}" ${F[k]===v?'selected':''}>${t}</option>`).join('')}</select>`;
  return head('Biens immobiliers',`${pl(l.length,'bien affiché','biens affichés')} sur ${D.biens.length}`,'biens','Ajouter')+`<div class="chips" data-scr="bt">${chip('type','Tous','Tous')}${TYPES.map(t=>chip('type',t,t==='Commercial'?'Locaux':PLUR[t],TI[t])).join('')}<span class="flt">${opt('op',[['','Vente et location'],['Vente','À vendre'],['Location','À louer']])}${opt('stat',[['actif','Actifs'],['clos','Vendus ou loués'],['tous','Tous les statuts']])}${opt('tri',[['recent','Plus récents'],['asc','Prix croissant'],['desc','Prix décroissant'],['int','Plus demandés']])}</span></div>`+
  (l.length?`<div class="grid">${l.map(carte).join('')}</div>`:D.biens.length?empty('Aucun bien trouvé','Modifiez les filtres ou la recherche pour élargir la liste.'):empty('Votre catalogue est vide','Chaque bien garde son prix, son propriétaire, son mandat et sa photo.','biens','Ajouter un bien'))},

visites(){
  const ok=v=>hit(bnom(v.bienId),cnom(v.clientId),v.agent,v.nature),late=D.visites.filter(v=>v.date<today()&&(v.statut==='Confirmée'||v.statut==='À confirmer'));
  let l=F.jour?D.visites.filter(v=>v.date===F.jour).sort((a,b)=>a.heure.localeCompare(b.heure)):F.vis==='avenir'?[...late,...avenir()]:D.visites.filter(v=>v.statut==='Effectuée'||v.statut==='Annulée').sort((a,b)=>b.date.localeCompare(a.date));l=l.filter(ok);
  const g=new Map;for(const v of l){const k=!F.jour&&F.vis==='avenir'&&v.date<today()?'Passés, à clôturer':jour(v.date);g.has(k)||g.set(k,[]);g.get(k).push(v)}
  return head('Visites et mandats',`${pl(avenir().length,'rendez-vous','rendez-vous')} à venir`,'visites','Planifier')+`<div class="card" style="margin-bottom:18px;padding-block:14px 6px">${week()}</div><div class="chips">${F.jour?`<button data-act="jour" data-v="${F.jour}" aria-pressed="true">${esc(jour(F.jour))} ${ic('x')}</button>`:chip('vis','avenir','À venir')+chip('vis','passe','Historique')}</div>`+
  ([...g].map(([d,a])=>`<h2 class="day">${esc(d)}</h2><div class="card list">${a.map(v=>`<div class="item vis"><span class="hr num">${esc(v.heure)}</span><span class="thumb">${pic(bien(v.bienId))}</span><button class="grow" data-act="edit" data-col="visites" data-id="${esc(v.id)}"><b>${esc(v.bienId?bnom(v.bienId):v.nature)}</b><br><small>${esc([v.nature,v.clientId&&cnom(v.clientId),v.agent&&'avec '+v.agent].filter(Boolean).join(' · '))}</small></button><div class="acts">${vtag(v.statut)}${v.statut==='À confirmer'?`<button class="btn sm" data-act="vst" data-id="${esc(v.id)}" data-v="Confirmée">Confirmer</button>`:''}${v.statut==='Confirmée'&&v.date<=today()?`<button class="btn sm" data-act="vst" data-id="${esc(v.id)}" data-v="Effectuée">${ic('ok')}Effectuée</button>`:''}</div></div>`).join('')}</div>`).join('')||empty('Aucun rendez-vous ici','Planifiez une visite, une signature ou un rendez-vous de mandat.','visites','Planifier'))},

clients(){
  const l=D.clients.filter(c=>hit(c.nom,c.tel,c.recherche,c.agent,bnom(c.bienId,' '))),lost=l.filter(c=>c.etape==='Perdu'),noms=['Contacts','En visite','Offre en cours','Signés'];
  return head('Clients',`${pl(D.clients.filter(c=>c.etape!=='Perdu'&&c.etape!=='Signé').length,'dossier en cours','dossiers en cours')}`,'clients','Ajouter')+(D.clients.length?`<div class="chips etp" data-scr="et">${ETAPES.map((e,i)=>chip('etape',e,`${noms[i]} (${l.filter(c=>c.etape===e).length})`)).join('')}</div><div class="kan" data-scr="kan">${ETAPES.map((e,i)=>{const a=l.filter(c=>c.etape===e);return `<section class="col ${F.etape===e?'on':''}" aria-label="${noms[i]}"><div class="row sp"><h2>${noms[i]}</h2><b>${a.length}</b></div>${a.map(c=>`<article class="card cl"><button data-act="edit" data-col="clients" data-id="${esc(c.id)}"><span class="row"><span class="av">${ini(c.nom)}</span><span class="grow"><b class="cut">${esc(c.nom)}</b><small class="cut">${esc(c.agent||'Sans agent')}</small></span></span><span class="mini"><span class="thumb">${bien(c.bienId)?pic(bien(c.bienId)):`<span class="nop">${ic('loupe')}</span>`}</span><span class="grow"><span class="cut">${esc(c.bienId?bnom(c.bienId):c.recherche||'Recherche à préciser')}</span><small class="num">${+c.budget?'Budget '+(c.budget>=1e6?mio(c.budget)+' M FCFA':fcfa(c.budget)):'Budget à préciser'}</small></span></span></button><div class="row wrap">${appel(c)}${wa(c)}${i<2?`<button class="btn sm grow" data-act="etape" data-id="${esc(c.id)}">${ETAPES[i+1]} ${ic('fleche')}</button>`:i===2?`<button class="btn sm go grow" data-act="vendre" data-id="${esc(c.id)}">Signer ${ic('fleche')}</button>`:''}</div></article>`).join('')||'<p class="m" style="padding:6px">Personne à cette étape.</p>'}</section>`}).join('')}</div>${lost.length?`<h2 class="day">Dossiers perdus</h2><div class="card list">${lost.map(c=>`<div class="item"><span class="av">${ini(c.nom)}</span><button class="grow" data-act="edit" data-col="clients" data-id="${esc(c.id)}"><b>${esc(c.nom)}</b><br><small>${esc(c.notes||c.recherche)}</small></button></div>`).join('')}</div>`:''}`:empty('Aucun client pour le moment','Ajoutez un contact, puis faites-le avancer jusqu\'à la signature.','clients','Ajouter un client'))},

messages(){
  const l=D.messages.filter(m=>(F.msg==='tous'||!m.traite)&&hit(cnom(m.clientId),m.texte,m.canal)).sort((a,b)=>String(b.date).localeCompare(String(a.date)));
  return head('Messages','Les échanges notés par toute l\'équipe','messages','Noter')+`<div class="chips">${chip('msg','traiter','À traiter')}${chip('msg','tous','Tous')}</div>`+(l.length?`<div class="card list">${l.map(m=>`<div class="item"><span class="av">${ini(cnom(m.clientId))}</span><button class="grow" data-act="edit" data-col="messages" data-id="${esc(m.id)}">${m.traite?'':'<span class="pt"></span>'}<b>${esc(cnom(m.clientId))}</b><br><small>${esc(m.canal)} ${m.sens==='Envoyé'?'envoyé':'reçu'}, ${esc(jour(String(m.date).slice(0,10)).toLowerCase())} à ${esc(String(m.date).slice(11,16))}</small><br>${esc(m.texte)}</button><div class="acts">${client(m.clientId)?wa(client(m.clientId)):''}<button class="btn sm" data-act="traite" data-id="${esc(m.id)}">${m.traite?'Rouvrir':ic('ok')+'Traité'}</button></div></div>`).join('')}</div>`:empty(F.msg==='traiter'&&D.messages.length?'Tout est traité':'Aucun échange noté','Un appel, un WhatsApp, un email : gardez une trace en une ligne.','messages','Noter un échange'))},

analytique(){
  const N=+F.per,ks=[...Array(N)].map((_,i)=>mkey(N-1-i)),pk=[...Array(N)].map((_,i)=>mkey(2*N-1-i)),inn=k=>D.ventes.filter(v=>k.includes(v.date?.slice(0,7))),l=inn(ks),p=inn(pk);
  const tot=ks.map(k=>sum(l.filter(v=>v.date.startsWith(k)),v=>v.commission)),mx=Math.max(1,...tot),c=sum(l,v=>v.commission),pc=sum(p,v=>v.commission),vt=l.filter(v=>v.operation!=='Location');
  const hb=(f,none)=>{const m={};l.forEach(v=>{const k=f(v)||none;m[k]=(m[k]||0)+(+v.commission||0)});const a=Object.entries(m).sort((x,y)=>y[1]-x[1]).slice(0,7),M=Math.max(1,...a.map(x=>x[1]));return a.map(([k,v])=>`<div class="hb"><div class="row sp"><span class="cut">${esc(k)}</span><b class="num">${mio(v)} M</b></div><div class="t"><i style="width:${v/M*100}%"></i></div></div>`).join('')||'<p class="m" style="margin-top:12px">Aucune transaction sur la période.</p>'};
  const rec=[...D.ventes].filter(v=>hit(v.libelle,cnom(v.clientId),v.agent,v.quartier)).sort((a,b)=>b.date.localeCompare(a.date));
  return head('Ventes et commissions','D\'après vos transactions enregistrées','ventes','Ajouter')+(!D.ventes.length?empty('Aucune transaction enregistrée','Enregistrez une vente ou une location pour voir vos commissions mois par mois.','ventes','Enregistrer une vente'):`<div class="chips">${[6,12].map(n=>`<button id="p${n}" data-act="flt" data-k="per" data-v="${n}" aria-pressed="${N===n}">${n} mois</button>`).join('')}</div>
  <section class="card kpi"><div><small>Commissions</small><strong class="num">${fcfa(c)}</strong><small>${pc?`${c>=pc?'+':'−'}${nf.format(Math.abs(Math.round((c-pc)/pc*100)))} % sur les ${N} mois précédents`:`sur ${N} mois`}</small></div><div><small>Volume des ventes</small><strong class="num">${mio(sum(vt,v=>v.montant))} M</strong><small>${pl(vt.length,'vente')}, ${pl(l.length-vt.length,'location')}</small></div><div><small>Commission moyenne</small><strong class="num">${mio(l.length?c/l.length:0)} M</strong><small>par transaction</small></div></section>
  <section class="card"><h2>Commissions par mois</h2><small>En millions de FCFA</small><div class="cols">${ks.map((k,i)=>`<div tabindex="0" class="${i===N-1?'last':''}" data-tip="${cap(fd(k+'-01',{month:'long',year:'numeric'}))} : ${fcfa(tot[i])}">${N===6||i===N-1||tot[i]===mx?mio(tot[i]):''}<i style="height:${tot[i]/mx*86}%"></i></div>`).join('')}</div><div class="xs">${ks.map(k=>`<span>${N===6?fd(k+'-01',{month:'short'}):fd(k+'-01',{month:'narrow'})}</span>`).join('')}</div></section>
  <div class="two"><section class="card"><h2>Par agent</h2>${hb(v=>v.agent,'Non attribué')}</section><section class="card"><h2>Par quartier</h2>${hb(v=>v.quartier,'Non précisé')}</section></div>
  <section class="card"><h2 style="margin-bottom:8px">Transactions</h2><table><thead><tr><th>Date</th><th>Bien</th><th>Agent</th><th class="r">Montant</th><th class="r">Commission</th></tr></thead><tbody>${rec.map(v=>`<tr data-act="edit" data-col="ventes" data-id="${esc(v.id)}"><td class="num">${fd(v.date,{day:'numeric',month:'short',year:'numeric'})}</td><td><button><b>${esc(v.libelle||bnom(v.bienId))}</b></button><br><small>${esc([v.operation,v.quartier].filter(Boolean).join(' · '))}</small></td><td>${esc(v.agent)}</td><td class="r num">${fcfa(v.montant)}</td><td class="r num"><b>${fcfa(v.commission)}</b></td></tr>`).join('')}</tbody></table></section>`)},

parametres(){
  const demo=COLS.reduce((t,c)=>t+D[c].filter(x=>x.demo).length,0),th=document.documentElement.dataset.theme;
  return head('Paramètres',chef()?"L'agence, l'équipe et votre compte":'Votre compte et vos exports')+`<div class="two" style="margin-top:0;align-items:start"><div class="stack">${chef()?`<form class="card pose" id="setf"><h2>L'agence</h2>${fields(SET,R,'r-')}<div class="df"><button class="btn go">Enregistrer</button></div></form>`:''}
  <form class="card pose" id="mdpf"><h2>Mot de passe</h2><input type="hidden" autocomplete="username" value="${esc(ME.email)}"><div class="form"><label class="full" for="mdp">Nouveau mot de passe<input id="mdp" type="password" autocomplete="new-password" minlength="10" required><small>Dix caractères au minimum.</small></label></div><div class="df"><button class="btn go">Changer</button></div></form></div>
  <div class="stack"><section class="card"><h2>Équipe</h2><div>${EQ.map(m=>`<div class="item"><span class="av">${ini(m.nom)}</span><div class="grow"><b>${esc(m.nom)}</b><br><small style="overflow-wrap:anywhere">${esc(m.email)}<br>${m.role==='responsable'?'Super Administrateur':'Agent'}</small></div>${chef()&&m.user_id!==ME.user_id?`<div class="acts"><button class="btn sm" data-act="mdpagent" data-id="${esc(m.user_id)}">Nouveau mot de passe</button><button class="btn sm" data-act="retirer" data-id="${esc(m.user_id)}">Retirer</button></div>`:''}</div>`).join('')}</div>${chef()?`<form id="eqf"><div class="form" style="padding:14px 0"><label for="eq-nom">Nom<input id="eq-nom" name="nom" required maxlength="80"></label><label for="eq-email">Email<input id="eq-email" name="email" type="email" required></label></div><button class="btn go">${ic('plus')}Ajouter un agent</button></form>`:''}</section>
  <section class="card"><h2>Apparence</h2><div class="chips" style="margin:12px 0 0;padding-inline:0">${[['light','Clair'],['dark','Sombre'],['auto','Auto']].map(([v,t])=>`<button id="th-${v}" data-act="theme" data-v="${v}" aria-pressed="${th===v}">${t}</button>`).join('')}</div></section>
  <section class="card"><h2>Exporter vers Excel</h2><p class="m" style="margin:4px 0 14px">Un fichier CSV par liste.</p><div class="row wrap">${COLS.map(c=>`<button class="btn sm" data-act="csv" data-c="${c}">${ic('tel')}${cap(c)}</button>`).join('')}</div></section>
  ${demo?`<section class="card"><h2>Données d'exemple</h2><p class="m" style="margin:4px 0 14px">${pl(demo,'fiche fictive','fiches fictives')} pour découvrir l'application. Vos propres fiches ne seront pas touchées.</p><button class="btn" id="wipe" data-act="wipe">Effacer les exemples</button></section>`:''}
  </div></div>`}
};
function fiche(b){
  if(!b)return empty('Ce bien n\'existe plus','Il a peut-être été supprimé par un membre de l\'équipe.')+'<p style="text-align:center;margin-top:16px"><a class="btn" href="#biens">Voir tous les biens</a></p>';
  const id=esc(b.id),vs=D.visites.filter(v=>v.bienId===b.id).sort((x,y)=>(y.date+y.heure).localeCompare(x.date+x.heure)),cs=D.clients.filter(c=>c.bienId===b.id&&c.etape!=='Perdu'),loue=b.operation==='Location';
  const sp=[[TI[b.type],b.type,loue?'À louer':'À vendre'],+b.surface&&['cadre',nf.format(b.surface)+' m²','Surface'],+b.chambres&&['lit',nf.format(b.chambres),+b.chambres>1?'Chambres':'Chambre'],!loue&&+b.surface&&+b.prix&&['analytique',fcfa(b.prix/b.surface),'Prix au m²']].filter(Boolean);
  return `<div class="fic"><div class="stack">
  <div class="vue"><a class="ico" href="#biens" aria-label="Retour aux biens">${ic('retour')}</a>${src(b)?pic(b,b.titre):`<span class="nop">${ic(TI[b.type]||'biens')}<button class="btn" data-act="edit" data-col="biens" data-id="${id}">${ic('plus')}Ajouter une photo</button></span>`}</div>
  <div class="stack" style="order:3"><div class="specs">${sp.map(([i,v,l])=>`<div>${ic(i)}<b class="num">${esc(v)}</b><small>${l}</small></div>`).join('')}</div>
  <section class="card"><h2 style="margin-bottom:8px">Description</h2><p class="desc">${b.description?esc(b.description):'<span class="m">Aucune description. Ajoutez-en une pour compléter l\'annonce.</span>'}</p></section>
  <div class="two" style="margin:0;align-items:start"><section class="card"><h2 style="margin-bottom:6px">Clients intéressés</h2>${cs.map(c=>`<button class="ev" data-act="edit" data-col="clients" data-id="${esc(c.id)}"><span class="av">${ini(c.nom)}</span><span class="grow"><b class="cut">${esc(c.nom)}</b><small class="cut">Étape : ${esc(c.etape.toLowerCase())}${+c.budget?' · '+mio(c.budget)+' M':''}</small></span></button>`).join('')||'<p class="m">Aucun client rattaché à ce bien.</p>'}</section>
  <section class="card"><h2 style="margin-bottom:6px">Rendez-vous</h2>${vs.map(v=>`<button class="ev" data-act="edit" data-col="visites" data-id="${esc(v.id)}"><span class="grow"><b class="cut">${esc(jour(v.date))} à ${esc(v.heure)}</b><small class="cut">${esc([v.nature,v.clientId&&cnom(v.clientId)].filter(Boolean).join(' · '))}</small></span>${vtag(v.statut)}</button>`).join('')||'<p class="m">Aucun rendez-vous pour ce bien.</p>'}</section></div></div>
  </div>
  <aside class="card cote stack"><div><h1>${esc(b.titre)}</h1>${loc(b)}<div class="pp num" style="margin-top:12px">${esc(prix(b))}</div></div>
  <dl><div><dt><label for="fst">Statut</label></dt><dd><select id="fst" data-statut="${id}">${STAT.map(s=>`<option ${s===b.statut?'selected':''}>${s}</option>`).join('')}</select></dd></div><div><dt>Commission estimée</dt><dd class="num">${fcfa(comm(b))}</dd></div><div><dt>Propriétaire</dt><dd>${esc(b.proprietaire||'À préciser')}</dd></div><div><dt>Mandat</dt><dd>${esc(b.mandat||'À préciser')}</dd></div></dl>
  <div class="actb"><button class="btn go" data-act="planifier" data-id="${id}">${ic('visites')}Planifier une visite</button><button class="btn" data-act="annonce" data-id="${id}" aria-label="Partager l'annonce">${ic('partage')}Partager</button><button class="btn" data-act="edit" data-col="biens" data-id="${id}" aria-label="Modifier le bien">${ic('stylo')}Modifier</button></div>
  ${actif(b)?`<button class="btn full" data-act="conclure" data-id="${id}">${ic('ok')}${loue?'Enregistrer la location':'Enregistrer la vente'}</button>`:''}</aside></div>`}
const appel=c=>digits(c.tel).length>7?`<a class="ico" href="tel:+${digits(c.tel)}" aria-label="Appeler ${esc(c.nom)}" title="Appeler">${ic('appel')}</a>`:'';
const wa=c=>digits(c.tel).length>7?`<a class="btn sm" href="https://wa.me/${digits(c.tel)}" target="_blank" rel="noopener">WhatsApp</a>`:'';
const comm=b=>b.operation==='Location'?+b.prix:(+b.prix||0)*(+R.taux||0)/100;

/* ---------- Affichage ---------- */
const COURT={accueil:'Accueil',biens:'Biens',visites:'Visites',clients:'Clients',messages:'Messages',analytique:'Ventes',parametres:'Réglages'};
const attente=()=>D.messages.filter(m=>!m.traite).length;
function chrome(){
  const hot=attente(),cnt={biens:D.biens.filter(actif).length,visites:avenir().length,clients:D.clients.filter(c=>c.etape!=='Perdu'&&c.etape!=='Signé').length},cr=k=>k===view?'aria-current="page"':'';
  $('nav').innerHTML=VIEWS.map(([k,t])=>`<a href="#${k}" ${cr(k)}>${ic(k)}<span class="long">${t}</span><span class="court">${COURT[k]}</span>${k==='messages'&&hot?`<b class="hot">${hot}</b>`:cnt[k]?`<b>${cnt[k]}</b>`:''}</a>`).join('');
  $('tabs').innerHTML=['accueil','biens','visites','clients'].map(k=>`<a href="#${k}" ${cr(k)}>${ic(k)}${COURT[k]}</a>`).join('')+`<button data-act="plus" aria-haspopup="dialog" ${['messages','analytique','parametres'].includes(view)?'aria-current="true"':''}>${ic('menu')}Plus${hot?`<b>${hot}</b>`:''}</button>`;
  $('agname').textContent=R.nom||'NBY Immo';$('who').textContent=ME.nom;$('role').textContent=chef()?'Super Administrateur':'Agent';$('meav').innerHTML=ini(ME.nom);
  $('bell').innerHTML=ic('cloche')+(hot?`<b>${hot}</b>`:'');$('bell').setAttribute('aria-label',hot?pl(hot,'message à traiter','messages à traiter'):'Messages');
  $('q').placeholder={visites:'Rechercher un rendez-vous',clients:'Rechercher un client',messages:'Rechercher un échange',analytique:'Rechercher une vente'}[view]||'Rechercher un bien, un quartier';
  document.body.dataset.page=SEL?'fiche':view;document.title=(SEL&&bien(SEL)?.titre||VIEWS.find(v=>v[0]===view)[1])+' · '+(R.nom||'NBY Immo');
}
let queued=0,listeY=0;
const later=()=>{if(!queued)queued=requestAnimationFrame(()=>{queued=0;draw()})};
function draw(){
  if(!ready)return;chrome();
  if(view==='parametres'&&dirty)return;
  const f=document.activeElement?.closest?.('#view')&&document.activeElement.id,pos=[...document.querySelectorAll('[data-scr]')].map(e=>[e.dataset.scr,e.scrollLeft]);
  $('view').innerHTML=V[view]();if(f)$(f)?.focus({preventScroll:true});for(const [k,x] of pos)if(x)document.querySelector(`[data-scr=${k}]`)?.scrollTo(x,0);
}
const lireHash=()=>{const [h,id]=location.hash.slice(1).split('/');return V[h]?[h,h==='biens'&&id?decodeURIComponent(id):null]:['accueil',null]};
function route(){if(!ready)return;const [n,id]=lireHash();if($('dlg').open)close();if(n===view&&id===SEL)return;
  const retour=view==='biens'&&SEL&&n==='biens'&&!id;if(n==='biens'&&view==='biens'&&id&&!SEL)listeY=scrollY;
  if(n!==view)$('q').value='';if(n!=='visites')F.jour='';view=n;SEL=id;dirty=false;draw();scrollTo(0,retour?listeY:0);$('view').focus({preventScroll:true})}
let tt;function toast(t,act){clearTimeout(tt);const e=$('toast');e.textContent=t;if(act){const b=document.createElement('button');b.textContent='Annuler';b.onclick=()=>{e.hidden=true;act()};e.append(b)}else e.style.paddingRight='18px';if(act)e.style.paddingRight='';e.hidden=false;tt=setTimeout(()=>e.hidden=true,act?8000:4000)}
const note=t=>{$('note').textContent=t||'';$('note').hidden=!t};

/* ---------- Enregistrement ---------- */
const why=e=>e?.code==='42501'||e?.code==='PGRST116'?"Cette fiche n'existe plus ou vous n'y avez pas accès.":e?.code?.startsWith?.('23')?'Une valeur saisie est refusée. Vérifiez les champs.':'Enregistrement impossible. Vérifiez votre connexion et réessayez.';
const CH={biens:['titre','type','operation','prix','statut','quartier','ville','surface','chambres','proprietaire','mandat','description','photo'],clients:['nom','tel','email','etape','budget','agent','recherche','notes','bienId'],visites:['nature','statut','date','heure','bienId','clientId','agent','notes'],ventes:['libelle','quartier','operation','date','montant','commission','bienId','clientId','agent'],messages:['clientId','canal','sens','texte','date','traite'],reglages:['nom','responsable','email','tel','ville','taux','objectif','agents']};
const sql=k=>({bienId:'bien_id',clientId:'client_id'}[k]||k);
const vers=(t,o)=>{const r={};for(const k of[...CH[t],'demo','cree','id'])if(o[k]!==undefined)r[sql(k)]=o[k]===''?null:o[k];return r};
const lire=r=>{const o={};for(const k in r)o[{bien_id:'bienId',client_id:'clientId'}[k]||k]=r[k]??'';return o};
const pose=(c,o)=>{const i=D[c].findIndex(x=>x.id===o.id);i<0?D[c].push(o):D[c][i]=o;later()};
const oter=(c,id)=>{D[c]=D[c].filter(x=>x.id!==id);if(c==='biens'||c==='clients')for(const l of COLS)D[l]=D[l].map(x=>x[c==='biens'?'bienId':'clientId']===id?{...x,[c==='biens'?'bienId':'clientId']:''}:x);later()};
const bon=({data,error})=>{if(error)throw error;return data};
store={
  async set(c,id,d){const o=lire(bon(await sb.from(c).upsert(vers(c,id?{...d,id}:d)).select().single()));pose(c,o);return o.id},
  async up(c,id,d){pose(c,lire(bon(await sb.from(c).update(vers(c,d)).eq('id',id).select().single())))},
  async del(c,id){bon(await sb.from(c).delete().eq('id',id));oter(c,id)},
  async cfg(d){R={...DEF,...lire(bon(await sb.from('reglages').update(vers('reglages',d)).eq('id','agence').select().single()))};later()}};
const up=async(c,id,d,msg)=>{try{await store.up(c,id,d);if(msg)toast(msg)}catch(e){toast(why(e))}};
const strip=o=>{const {id,...d}=o;return d};

/* ---------- Formulaires ---------- */
const bopt=()=>[['','Aucun'],...D.biens.map(b=>[b.id,`${b.titre}, ${b.quartier}`])],copt=()=>[['','Aucun'],...[...D.clients].sort((a,b)=>a.nom.localeCompare(b.nom)).map(c=>[c.id,c.nom])];
const SET=[['nom',"Nom de l'agence",'text',1],['responsable','Responsable','text'],['email','Email','email'],['tel','Téléphone','tel'],['ville','Ville','text'],['taux','Commission sur vente (%)','number'],['objectif','Objectif mensuel de commissions (FCFA)','money',0,0,1],['agents','Autres agents, sans compte (séparés par des virgules)','area',0,0,1]];
const FORMS={
biens:['bien',()=>[['titre','Titre','text',1,0,1],['type','Type','sel',0,TYPES],['operation','Opération','sel',0,['Vente','Location']],['prix','Prix ou loyer mensuel (FCFA)','money',1],['statut','Statut','sel',0,STAT],['quartier','Quartier','text',1],['ville','Ville','text'],['surface','Surface (m²)','number'],['chambres','Chambres','number'],['proprietaire','Propriétaire','text'],['mandat','Mandat','sel',0,['Simple','Exclusif']],['photo','Photo','photo',0,0,1],['description','Description','area',0,0,1]],()=>({type:'Villa',operation:'Vente',statut:'Disponible',ville:R.ville,mandat:'Simple'})],
clients:['client',()=>[['nom','Nom','text',1],['tel','Téléphone (avec +242)','tel'],['email','Email','email'],['etape','Étape','sel',0,[...ETAPES,'Perdu']],['budget','Budget (FCFA)','money'],['agent','Agent','agent'],['bienId','Bien qui intéresse','sel',0,bopt(),1],['recherche','Recherche','text',0,0,1],['notes','Notes','area',0,0,1]],()=>({etape:'Contact',agent:ME.nom})],
visites:['rendez-vous',()=>[['nature','Nature','sel',0,['Visite','Signature','Mandat','Portes ouvertes']],['statut','Statut','sel',0,['À confirmer','Confirmée','Effectuée','Annulée']],['date','Date','date',1],['heure','Heure','time',1],['bienId','Bien','sel',0,bopt(),1],['clientId','Client','sel',0,copt()],['agent','Agent','agent'],['notes','Notes','area',0,0,1]],()=>({nature:'Visite',statut:'À confirmer',date:addDays(today(),1),heure:'10:00',agent:ME.nom})],
ventes:['transaction',()=>[['bienId','Bien du catalogue','sel',0,bopt(),1],['libelle','Libellé','text',1],['quartier','Quartier','text'],['operation','Opération','sel',0,['Vente','Location']],['date','Date de signature','date',1],['montant','Prix ou loyer mensuel (FCFA)','money',1],['commission','Commission (FCFA)','money',1],['clientId','Client','sel',0,copt()],['agent','Agent','agent']],()=>({operation:'Vente',date:today(),agent:ME.nom})],
messages:['échange',()=>[['clientId','Client','sel',0,copt()],['canal','Canal','sel',0,['WhatsApp','Appel','SMS','Email','En agence']],['sens','Sens','sel',0,['Reçu','Envoyé']],['texte','Résumé','area',1,0,1]],()=>({canal:'WhatsApp',sens:'Reçu'})]};
const money=v=>digits(v)?nf.format(+digits(v)):'';
function fields(list,d,p){return `<div class="form">${list.map(([k,l,t,req,o,full])=>{const id=p+k,v=d[k]??'',a=`id="${id}" name="${k}" ${req?'required':''}`;
  const c=t==='sel'?`<select ${a}>${o.map(x=>{const [val,txt]=Array.isArray(x)?x:[x,x];return `<option value="${esc(val)}" ${val===v?'selected':''}>${esc(txt)}</option>`}).join('')}</select>`:t==='area'?`<textarea ${a}>${esc(v)}</textarea>`:t==='money'?`<input ${a} inputmode="numeric" data-money value="${esc(money(v))}">`:t==='agent'?`<input ${a} list="ags" value="${esc(v)}"><datalist id="ags">${agents().map(x=>`<option value="${esc(x)}">`).join('')}</datalist>`:t==='photo'?`<span class="up"><span class="ap" id="ap">${src(d)?`<img src="${src(d)}" alt="">`:`<span class="nop">${ic('biens')}</span>`}</span><span><b>${src(d)?'Remplacer la photo':'Choisir une photo'}</b><small>JPEG ou PNG, réduite avant envoi.</small></span><input id="${id}" type="file" accept="image/*" data-photo></span>`:`<input ${a} type="${t}" ${t==='number'?'min="0" step="any"':''} value="${esc(v)}">`;
  return `<label class="${full?'full':''}" for="${id}">${l}${c}</label>`}).join('')}</div>`}
const read=(f,list)=>{const o={};for(const [k,,t] of list){const e=f.elements[k];if(!e)continue;o[k]=t==='money'?+digits(e.value):t==='number'?(e.value===''?'':+e.value):e.value.trim()}return o};
function open(col,id,preset){
  if(!ready)return toast('Vos données se chargent encore.');
  const [nom,fl,def]=FORMS[col],old=id?by(col,id):null;if(id&&!old)return;const fem=nom==='transaction';
  cur={col,id,list:fl()};const d={...(old||def()),...preset};
  $('dlg').innerHTML=`<form novalidate id="ef"><div class="dh row sp"><h2 id="dt">${old?'Modifier':fem?'Nouvelle':nom==='échange'?'Nouvel':'Nouveau'} ${old?(fem?'la ':nom==='échange'?"l'":'le '):''}${nom}</h2><button type="button" class="ico" data-act="close" aria-label="Fermer">${ic('x')}</button></div>${fields(cur.list,d,'f-')}<p class="err" id="ferr" role="alert" hidden></p><div class="df">${old?'<button type="button" class="btn del" data-act="del">Supprimer</button>':''}<button class="btn go">Enregistrer</button></div></form>`;
  $('dlg').className='';if(!$('dlg').open)$('dlg').showModal();if(!old&&matchMedia('(pointer:fine)').matches)$('dlg').querySelector('input,select')?.focus();
}
const close=()=>{$('dlg').close();cur=null};
const ferr=t=>{const e=$('ferr');if(e){e.textContent=t;e.hidden=!t}};
async function shrink(f){const b=await createImageBitmap(f),s=Math.min(1,1600/Math.max(b.width,b.height)),c=document.createElement('canvas');c.width=b.width*s;c.height=b.height*s;c.getContext('2d').drawImage(b,0,0,c.width,c.height);return new Promise((r,j)=>c.toBlob(x=>x?r(x):j(),'image/jpeg',.84))}
async function submit(f){
  const {col,id,list}=cur,bad=[...f.elements].find(e=>!e.checkValidity());
  if(bad){ferr(`Complétez le champ « ${bad.labels[0].firstChild.textContent} ».`);return bad.focus()}
  const d=read(f,list),old=id?strip(by(col,id)||{}):{},b=f.querySelector('.go');b.disabled=true;b.textContent='Enregistrement…';ferr('');
  try{
    const file=f.querySelector('[data-photo]')?.files[0];
    if(file){let blob;try{blob=await shrink(file)}catch{throw{txt:"Cette image n'a pas pu être lue. Essayez un fichier JPEG ou PNG."}}try{const n=crypto.randomUUID()+'.jpg',{error}=await sb.storage.from('photos').upload(n,blob,{contentType:'image/jpeg',cacheControl:'31536000'});if(error)throw error;d.photo=n}catch(e){throw{txt:"La photo n'a pas pu être envoyée. "+(e?.message||'')}}}
    const o={...old,...d};if(!id){o.cree=stamp();if(col==='messages'){o.date=stamp();o.traite=o.sens==='Envoyé'}}
    await store.set(col,id,o);
    if(col==='ventes'&&!id){
      if(o.bienId&&bien(o.bienId))await store.up('biens',o.bienId,{statut:o.operation==='Location'?'Loué':'Vendu'});
      if(o.clientId&&client(o.clientId))await store.up('clients',o.clientId,{etape:'Signé'});}
    if(col==='visites'&&o.statut==='Effectuée')await advance(o);
    close();toast({ventes:'Transaction enregistrée',clients:'Client enregistré',biens:'Bien enregistré',visites:'Rendez-vous enregistré',messages:'Échange enregistré'}[col]);
  }catch(e){b.disabled=false;b.textContent='Enregistrer';ferr(e?.txt||why(e))}
}
const advance=async v=>{const c=client(v.clientId);if(c?.etape==='Contact')await store.up('clients',c.id,{etape:'Visite'})};
const annonce=b=>[`${b.titre} – ${b.operation==='Location'?'à louer':'à vendre'}`,[b.quartier,b.ville].filter(Boolean).join(', '),[b.surface&&nf.format(b.surface)+' m²',b.chambres&&pl(+b.chambres,'chambre')].filter(Boolean).join(' · '),'Prix : '+prix(b),b.description&&'\n'+b.description,`\n${R.nom}${R.tel?' – '+R.tel:''}`].filter(Boolean).join('\n');

/* ---------- Actions ---------- */
const A={
new:e=>open(e.dataset.col),edit:e=>open(e.dataset.col,e.dataset.id),close,
cat(e){Object.assign(F,{type:e.dataset.v,op:'',stat:'actif'})},
jour(e){F.jour=F.jour===e.dataset.v&&view==='visites'?'':e.dataset.v;if(view==='visites')draw();else{const j=F.jour;location.hash='#visites';F.jour=j}},
theme(e){const v=e.dataset.v;document.documentElement.dataset.theme=v;try{localStorage.setItem('nby-theme',v)}catch{}document.querySelectorAll('[data-act=theme]').forEach(b=>b.setAttribute('aria-pressed',b===e))},
plus(){const hot=attente();$('dlg').className='menu';$('dlg').innerHTML=`<div class="dh row sp"><h2 id="dt">Menu</h2><button type="button" class="ico" data-act="close" aria-label="Fermer">${ic('x')}</button></div><nav class="plus">${['messages','analytique','parametres'].map(k=>`<a href="#${k}" ${k===view?'aria-current="page" data-act="close"':''}>${ic(k)}${VIEWS.find(v=>v[0]===k)[1]}${k==='messages'&&hot?`<b>${hot}</b>`:''}</a>`).join('')}<button data-act="sortir">${ic('sortir')}Se déconnecter</button></nav>`;$('dlg').showModal()},
planifier(e){open('visites',null,{bienId:e.dataset.id})},
conclure(e){open('ventes',null,vfrom(bien(e.dataset.id)))},
voir(e){const i=$('l-mdp'),v=i.type==='password';i.type=v?'text':'password';e.setAttribute('aria-label',v?'Masquer le mot de passe':'Afficher le mot de passe');e.setAttribute('aria-pressed',v)},
flt(e){F[e.dataset.k]=e.dataset.k==='per'?+e.dataset.v:e.dataset.v;draw()},
async del(e){const {col,id}=cur,o=strip(by(col,id));e.disabled=true;const lk=col==='biens'?'bienId':col==='clients'?'clientId':'',liens=lk?COLS.flatMap(c=>D[c].filter(x=>x[lk]===id).map(x=>[c,x.id])):[];try{await store.del(col,id);if(col==='biens'&&SEL===id)location.hash='#biens';close();toast('Fiche supprimée',async()=>{try{await store.set(col,id,o);for(const [c,i] of liens)await store.up(c,i,{[lk]:id})}catch(x){toast(why(x))}})}catch(x){e.disabled=false;ferr(why(x))}},
async vst(e){e.disabled=true;const v=by('visites',e.dataset.id);await up('visites',v.id,{statut:e.dataset.v},'Rendez-vous : '+e.dataset.v.toLowerCase());if(e.dataset.v==='Effectuée')advance(v).catch(()=>{});later()},
etape(e){const c=client(e.dataset.id);e.disabled=true;const p=c.etape,n=ETAPES[ETAPES.indexOf(p)+1];store.up('clients',c.id,{etape:n}).then(()=>toast(`${c.nom} : étape ${n.toLowerCase()}`,()=>up('clients',c.id,{etape:p}))).catch(x=>{toast(why(x));later()})},
vendre(e){const c=client(e.dataset.id),b=bien(c.bienId);open('ventes',null,{clientId:c.id,agent:c.agent,...(b?vfrom(b):{})})},
traite(e){e.disabled=true;const m=by('messages',e.dataset.id);up('messages',m.id,{traite:!m.traite})},
annonce(e){const t=annonce(bien(e.dataset.id));$('dlg').className='menu';$('dlg').innerHTML=`<div class="dh row sp"><h2 id="dt">Partager l'annonce</h2><button type="button" class="ico" data-act="close" aria-label="Fermer">${ic('x')}</button></div><pre id="acc">${esc(t)}</pre><div class="df"><button class="btn grow" data-act="copier" data-msg="Annonce copiée">${ic('copie')}Copier</button><a class="btn go grow" href="https://wa.me/?text=${encodeURIComponent(t)}" target="_blank" rel="noopener">WhatsApp</a></div>`;$('dlg').showModal()},
async wipe(e){if(!e.dataset.sure){e.dataset.sure=1;e.textContent='Confirmer : effacer définitivement';return}e.disabled=true;try{for(const c of['messages','ventes','visites','clients','biens']){bon(await sb.from(c).delete().eq('demo',true));D[c].filter(x=>x.demo).forEach(x=>oter(c,x.id))}toast('Exemples effacés')}catch(x){toast(why(x))}later()},
async csv(e){const c=e.dataset.c,k=[...new Set(D[c].flatMap(Object.keys))].filter(x=>!['id','demo','photo'].includes(x)),q=(v,x)=>{let s=String(x==='bienId'?(v?bnom(v):''):x==='clientId'?(v?cnom(v):''):v??'');if(typeof v==='string'&&/^[=+\-@\t]/.test(s))s="'"+s;return '"'+s.replace(/"/g,'""')+'"'};
  const b=new Blob(['\ufeff'+[k.map(x=>x.replace('Id','')).join(';'),...D[c].map(r=>k.map(x=>q(r[x],x)).join(';'))].join('\r\n')],{type:'text/csv'}),a=document.createElement('a');a.href=URL.createObjectURL(b);a.download=`nby-immo-${c}.csv`;a.click();setTimeout(()=>URL.revokeObjectURL(a.href),1000)},
recharger(){location.reload()},
async sortir(){await sb.auth.signOut({scope:'local'});location.reload()},
async retirer(e){const m=EQ.find(x=>x.user_id===e.dataset.id);if(!e.dataset.sure){e.dataset.sure=1;e.textContent='Confirmer le retrait';return}e.disabled=true;try{await equipe({action:'retirer',id:m.user_id});await chargeEquipe();toast(`${m.nom} n'a plus accès`);draw()}catch(x){e.disabled=false;toast(x.message)}},
async mdpagent(e){const m=EQ.find(x=>x.user_id===e.dataset.id);if(!e.dataset.sure){e.dataset.sure=1;e.textContent='Confirmer le changement';return}e.disabled=true;try{acces(m,(await equipe({action:'reinitialiser',id:m.user_id})).motdepasse)}catch(x){toast(x.message)}draw()},
async copier(e){try{await navigator.clipboard.writeText($('acc').textContent);$('dlg').close();toast(e.dataset.msg)}catch{toast('Sélectionnez le texte pour le copier.')}}
};
const vfrom=b=>({bienId:b.id,libelle:b.titre,quartier:b.quartier,operation:b.operation,montant:b.prix,commission:Math.round(comm(b))});
document.addEventListener('click',e=>{const a=e.target.closest('[data-act]');if(a)A[a.dataset.act]?.(a)});
const equipe=async body=>{const {data,error}=await sb.functions.invoke('equipe',{body});if(error){let t;try{t=(await error.context.json()).erreur}catch{}throw Error(t||'Connexion impossible. Réessayez.')}return data};
const chargeEquipe=async()=>{EQ=bon(await sb.from('membres').select().order('cree'))};
const acces=(m,p)=>{$('dlg').className='menu';$('dlg').innerHTML=`<div class="dh row sp"><h2 id="dt">Accès de ${esc(m.nom)}</h2><button type="button" class="ico" data-act="close" aria-label="Fermer">${ic('x')}</button></div><p style="padding:0 26px 16px">Transmettez ces informations à votre agent. Le mot de passe ne sera plus affiché ; il pourra le changer dans Paramètres.</p><pre id="acc">${esc(`${location.origin}\nEmail : ${m.email}\nMot de passe : ${p}`)}</pre><div class="df"><button class="btn go" data-act="copier" data-msg="Accès copiés">${ic('copie')}Copier</button></div>`;if(!$('dlg').open)$('dlg').showModal()};
document.addEventListener('submit',async e=>{e.preventDefault();if(e.target.id==='ef')submit(e.target);
  if(e.target.id==='eqf'){const f=e.target,b=f.querySelector('.go'),m={nom:f.elements.nom.value.trim(),email:f.elements.email.value.trim()};b.disabled=true;try{const {motdepasse}=await equipe({action:'ajouter',...m});await chargeEquipe();dirty=false;draw();acces(m,motdepasse)}catch(x){b.disabled=false;toast(x.message)}}
  if(e.target.id==='mdpf'){const b=e.target.querySelector('.go');b.disabled=true;const {error}=await sb.auth.updateUser({password:$('mdp').value});b.disabled=false;if(error)toast(error.code==='same_password'?'Choisissez un mot de passe différent.':"Le mot de passe n'a pas pu être changé. Reconnectez-vous puis réessayez.");else{$('mdp').value='';dirty=false;toast('Mot de passe changé')}}
  if(e.target.id==='logf')connexion(e.target);
  if(e.target.id==='setf'){const b=e.target.querySelector('.go');b.disabled=true;store.cfg({...R,...read(e.target,SET)}).then(()=>{dirty=false;toast('Paramètres enregistrés');later()}).catch(x=>{toast(why(x));b.disabled=false})}});
document.addEventListener('input',e=>{const t=e.target;
  if(t.id==='q'){if((SEL||!['biens','visites','clients','messages','analytique'].includes(view))&&t.value){const v=t.value;view='biens';SEL=null;F.stat='tous';F.type='Tous';F.op='';dirty=false;history.replaceState(null,'','#biens');t.value=v}draw();return}
  if(t.closest('#setf,#eqf,#mdpf'))dirty=true;
  if('money' in t.dataset){const p=digits(t.value.slice(0,t.selectionStart)).length;t.value=money(t.value);let i=0,n=0;while(n<p&&i<t.value.length)if(/\d/.test(t.value[i++]))n++;t.setSelectionRange(i,i);
    if(t.id==='f-montant'){const o=$('f-operation').value;$('f-commission').value=money(Math.round(comm({operation:o,prix:+digits(t.value)})))}}});
document.addEventListener('change',e=>{const t=e.target;
  if(t.dataset.statut)up('biens',t.dataset.statut,{statut:t.value},'Statut : '+t.value.toLowerCase());
  if('photo' in t.dataset&&t.files[0]){const i=new Image;i.onload=()=>URL.revokeObjectURL(i.src);i.alt='';i.src=URL.createObjectURL(t.files[0]);$('ap').replaceChildren(i)}
  if(t.matches('.chips select')){F[t.dataset.k]=t.value;draw()}
  if(cur?.col==='ventes'&&t.id==='f-bienId'&&bien(t.value)){const v=vfrom(bien(t.value));for(const k of['libelle','quartier','operation'])$('f-'+k).value=v[k]??'';for(const k of['montant','commission'])$('f-'+k).value=money(v[k])}
  if(cur?.col==='ventes'&&t.id==='f-operation')$('f-commission').value=money(Math.round(comm({operation:t.value,prix:+digits($('f-montant').value)})))});
$('dlg').addEventListener('close',()=>cur=null);
$('dlg').addEventListener('click',e=>{if(e.target===$('dlg')&&!cur)$('dlg').close()});
const tip=e=>{const t=e.target.closest?.('[data-tip]'),p=$('tip');if(!t)return p.hidden=true;p.textContent=t.dataset.tip;p.hidden=false;const r=t.getBoundingClientRect(),x=e.clientX||r.left+r.width/2,y=e.clientY||r.top;p.style.left=Math.max(8,Math.min(innerWidth-p.offsetWidth-8,x-p.offsetWidth/2))+'px';p.style.top=Math.max(8,y-p.offsetHeight-14)+'px'};
document.addEventListener('pointermove',tip);document.addEventListener('focusin',tip);document.addEventListener('pointerleave',()=>$('tip').hidden=true);
addEventListener('hashchange',route);

/* ---------- Connexion et démarrage ---------- */
const activation=()=>location.hash==='#activation';
function ecran(){
  const n=activation(),ch=(i,l,t,ac,x='')=>`<label for="${i}">${l}<input id="${i}" type="${t}" autocomplete="${ac}" required ${x}></label>`;
  $('login').innerHTML=`<div class="art"><img src="img/connexion.webp" alt=""><p>Toute l'agence au même endroit</p></div><form id="logf"><img src="favicon.svg" alt="" width="56" height="56"><div class="ti"><h1>${n?"Activer l'agence":'NBY Immo'}</h1><p>${n?'Créez le compte du responsable avec votre code à usage unique.':"Connectez-vous à l'espace de gestion de l'agence."}</p></div>${n?ch('l-code',"Code d'activation",'text','off')+ch('l-nom','Votre nom','text','name','maxlength="80"'):''}${ch('l-email','Email','email','username')}<label for="l-mdp">Mot de passe<span class="mdp"><input id="l-mdp" type="password" autocomplete="${n?'new-password':'current-password'}" required ${n?'minlength="10"':''}><button type="button" class="ico" data-act="voir" aria-label="Afficher le mot de passe" aria-pressed="false">${ic('oeil')}</button></span></label><p class="err" id="lerr" role="alert" hidden></p><button class="btn go">${n?'Créer mon compte':'Se connecter'}</button><small>${n?'Dix caractères au minimum pour le mot de passe.':"Mot de passe oublié ? Demandez-en un nouveau au responsable de l'agence."}</small></form>`;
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
