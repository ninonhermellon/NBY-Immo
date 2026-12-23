/* Modèles de documents : écrits dans l'application, ou repris d'un fichier Word, PDF ou image de l'agence.
   Le fichier sert de fond, l'application complète les informations. Tout se passe sur l'appareil. */
const SEAU='modeles';
const VEX={bailleur:'Paul Mabiala',locataire:'Grâce Nsona',client:'Grâce Nsona',proprietaire:'Paul Mabiala',bien:'Villa Les Manguiers',adresse:'12 avenue de la Paix, Moungali, Brazzaville',logement:'Appartement 3',type:'Gestion',prix:'45 000 000 FCFA',loyer:'250 000 FCFA',caution:'500 000 FCFA',taux:'10',debut:'01/01/2027',fin:'31/12/2027',echeance:'5',mois:'janvier 2027',montant:'250 000 FCFA',mode:'Espèces',numero:'REC-2027-0001',motif:'Loyer de janvier 2027',agence:'NBY Immo Brazzaville',ville:'Brazzaville',date:'05/01/2027',tel:'+242 06 000 00 00',domicile:'8 rue Mbochis, Poto-Poto, Brazzaville',lettres:'deux cent cinquante mille francs CFA'};
const SIGM={bail:[['sig_agence','Signature de l\'agence'],['sig_client','Signature du locataire']],mandat:[['sig_proprietaire','Signature du propriétaire'],['sig_agence','Signature de l\'agence']]};
const infosDe=(t,w)=>[...TM[t][1].map(k=>[k,LV[k]]),...(w?[]:SIGM[t]||[])], nomInfo=(t,k)=>infosDe(t).find(x=>x[0]===k)?.[1]||k;

/* ---------- Outils chargés seulement quand on en a besoin ---------- */
const OUTIL={};
const script=u=>OUTIL[u]??=new Promise((ok,ko)=>{const s=document.createElement('script');s.src=u;s.onload=ok;s.onerror=()=>{delete OUTIL[u];s.remove();ko({txt:'Le lecteur de documents n\'a pas pu être chargé. Vérifiez votre connexion et réessayez.'})};document.head.append(s)});
const outilWord=async()=>{await script('vendor/jszip-3.10.1.js');await script('vendor/docx-preview-0.3.7.js')};
const outilPdf=()=>OUTIL.pdf??=import('./vendor/pdf-4.10.38.js').then(m=>{m.GlobalWorkerOptions.workerSrc='vendor/pdf-worker-4.10.38.js';return m}).catch(()=>{delete OUTIL.pdf;throw{txt:'Le lecteur de PDF n\'a pas pu être chargé. Vérifiez votre connexion, ou mettez votre navigateur à jour.'}});

/* ---------- Fichier choisi vers pages (PDF, images) ---------- */
const enJpeg=c=>new Promise((r,j)=>c.toBlob(b=>b?r(b):j({txt:'Cette page n\'a pas pu être préparée.'}),'image/jpeg',.86));
async function pagesImage(f){let b;try{b=await createImageBitmap(f)}catch{throw{txt:`« ${f.name} » n'a pas pu être lu. Essayez une image JPEG ou PNG.`}}
  const s=Math.min(1,1654/b.width,2600/b.height),c=document.createElement('canvas'),g=c.getContext('2d');c.width=Math.round(b.width*s);c.height=Math.round(b.height*s);g.fillStyle='#fff';g.fillRect(0,0,c.width,c.height);g.drawImage(b,0,0,c.width,c.height);b.close();return [{blob:await enJpeg(c),r:+(c.height/c.width).toFixed(4)}]}
async function pagesPdf(f,dit){const L=await outilPdf();let d;const t=L.getDocument({data:await f.arrayBuffer(),isEvalSupported:false});
  try{d=await t.promise}catch(e){throw{txt:e?.name==='PasswordException'?'Ce PDF est protégé par un mot de passe. Enregistrez-le sans mot de passe.':'Ce PDF n\'a pas pu être lu.'}}
  try{if(d.numPages>15)throw{txt:'Ce PDF dépasse 15 pages. Gardez seulement les pages à remplir.'};const P=[];
    for(let i=1;i<=d.numPages;i++){dit(`Préparation de la page ${i} sur ${d.numPages}…`);const p=await d.getPage(i),a=p.getViewport({scale:1}),v=p.getViewport({scale:Math.min(1654/a.width,2600/a.height)}),c=document.createElement('canvas');c.width=Math.round(v.width);c.height=Math.round(v.height);
      await p.render({canvasContext:c.getContext('2d',{alpha:false}),viewport:v}).promise;P.push({blob:await enJpeg(c),r:+(c.height/c.width).toFixed(4)});c.width=0;p.cleanup()}
    return P}finally{t.destroy()}}

/* ---------- Word : les espaces à remplir sont repérés, puis complétés dans le fichier lui-même ---------- */
// Trois sortes d'espaces : une date à trous, une suite de points ou de traits, un nom entre accolades
const TROU=/[._…]+\s*\/\s*[._…]+\s*\/\s*[._…]+|[._…]*(?:…[ ._…]*…|\.{4}|_{3})[._…]*|\{+[^{}]{1,40}\}+/g;
const cleDe=(s,t)=>{const n=nrm(s.replace(/[{}]/g,''));return infosDe(t,1).find(([k,l])=>nrm(k)===n||nrm(l)===n)?.[0]};
// rend(numéro, texte trouvé, clé écrite dans le fichier) donne le texte à mettre, ou null pour ne rien changer
async function traiteWord(blob,type,rempl,rend){
  await outilWord();let z;try{z=await JSZip.loadAsync(blob)}catch{throw{txt:'Ce fichier Word n\'a pas pu être lu. Enregistrez-le de nouveau au format .docx.'}}
  if(!z.file('word/document.xml'))throw{txt:'Ce fichier n\'est pas un document Word .docx.'};
  const W='http://schemas.openxmlformats.org/wordprocessingml/2006/main',noms=['word/document.xml',...Object.keys(z.files).filter(n=>/^word\/(header|footer)\d*\.xml$/.test(n)).sort()];let n=0;
  for(const nom of noms){const x=new DOMParser().parseFromString(await z.file(nom).async('string'),'application/xml');if(x.querySelector('parsererror'))continue;const AC=new Map;
    for(const p of x.getElementsByTagNameNS(W,'p')){
      const ts=[...p.getElementsByTagNameNS(W,'t')].filter(t=>{let e=t.parentNode;while(e.localName!=='p'||e.namespaceURI!==W)e=e.parentNode;return e===p}),s=ts.map(t=>t.textContent).join('');
      // Une zone de texte est écrite deux fois dans le fichier : les deux copies portent les mêmes numéros
      const ac=p.closest('AlternateContent');if(ac&&!AC.has(ac))AC.set(ac,n);const dup=p.closest('Fallback');let k=dup?AC.get(ac):n;
      if(!s){if(!dup)n=k;continue}
      const H=[];for(const m of s.matchAll(TROU)){const c=m[0][0]==='{'?cleDe(m[0],type):null;if(m[0][0]==='{'&&!c)continue;H.push([m.index,m.index+m[0].length,rend(c?null:k++,m[0],c)])}
      if(dup)AC.set(ac,k);else n=k;
      for(const [i,r] of rempl.entries())if(r.txt)for(let d=s.indexOf(r.txt);d>=0;d=s.indexOf(r.txt,d+r.txt.length))if(!H.some(h=>h[0]<d+r.txt.length&&h[1]>d))H.push([d,d+r.txt.length,rend('t'+i,r.txt,r.cle)]);
      for(const [a,b,v] of H.filter(h=>h[2]!=null).sort((a,b)=>b[0]-a[0])){let o=0,fait=0;for(const t of ts){const l=t.textContent,f=o+l.length;if(f>a&&o<b){t.textContent=l.slice(0,Math.max(0,a-o))+(fait?'':v)+l.slice(Math.min(l.length,b-o));t.setAttributeNS('http://www.w3.org/XML/1998/namespace','xml:space','preserve');fait=1}o=f}}
    }
    z.file(nom,new XMLSerializer().serializeToString(x))}
  return {n,blob:await z.generateAsync({type:'blob',mimeType:MIMES.docx,compression:'DEFLATE'})}}
const remplitWord=(blob,type,champs,v)=>{const par=new Map(champs.filter(c=>c.n!=null).map(c=>[c.n,c.cle]));return traiteWord(blob,type,champs.filter(c=>c.txt),(n,t,c)=>{const x=v[c||par.get(n)];return x==null||x===''?c?vide2:null:String(x)})};
// Affichage page par page : ce qui dépasse d'une page passe sur la suivante
async function montreWord(blob,cible){
  await docx.renderAsync(blob,cible,cible,{className:'dx',inWrapper:false,ignoreFonts:true,ignoreLastRenderedPageBreak:true,renderAltChunks:false,renderComments:false,renderChanges:false});
  cible.querySelectorAll('a[href]').forEach(a=>{if(!/^(https?:|mailto:|tel:|#)/i.test(a.getAttribute('href')))a.removeAttribute('href')});
  for(let s=cible.querySelector('section.dx'),g=0;s&&g<60;s=s.nextElementSibling,g++){const a=s.querySelector(':scope>article'),h=parseFloat(getComputedStyle(s).minHeight);if(!a||!h||s.offsetHeight<=h+2)continue;
    const n=s.cloneNode(true),na=n.querySelector(':scope>article');na.replaceChildren();const trop=()=>s.offsetHeight>h+2;
    while(trop()&&a.children.length>1)na.prepend(a.lastElementChild);
    // Une ligne de tableau reste entière ; un titre ne reste pas seul en bas de page
    const der=na.firstElementChild,c=der?.tagName==='TABLE'&&der.rows.length>1?der:a.lastElementChild?.tagName==='TABLE'&&trop()?a.lastElementChild:null;
    if(c){const b=c.cloneNode(true);b.querySelectorAll('tr').forEach(r=>r.remove());const hote=b.tBodies[0]||b;if(c===der){const t=c.cloneNode(false);[...c.children].filter(e=>e.tagName==='COLGROUP').forEach(e=>t.append(e.cloneNode(true)));a.append(t);while(c.rows.length){t.append(c.rows[0]);if(trop()){c.querySelector('colgroup')?.after(t.rows[t.rows.length-1]);break}}if(!t.rows.length)t.remove();if(!c.rows.length)c.remove()}
      else{while(trop()&&c.rows.length>1)hote.prepend(c.rows[c.rows.length-1]);if(hote.children.length)na.prepend(b)}}
    if(!na.children.length)break;s.after(n)}
  // À l'impression, la feuille prend le format du document
  const u=cible.querySelector('section.dx');if(u){const y=document.createElement('style');y.media='print';y.textContent=`@page{margin:0;size:${parseFloat(u.style.width)||595.3}pt ${parseFloat(u.style.minHeight)||841.9}pt}`;cible.append(y)}
}
// Le document garde sa vraie taille, puis se réduit à la largeur de l'écran
const ajuste=e=>{const l=e.parentElement?.clientWidth,s=e.querySelector('section.dx');if(l&&s){const w=parseFloat(s.style.width)*(/pt$/.test(s.style.width)?4/3:1)||794;e.style.zoom=Math.max(e.parentElement.id==='mdw'?.75:0,Math.min(1,l/w))}};
addEventListener('resize',()=>document.querySelectorAll('.wdp').forEach(ajuste));

/* ---------- Fichiers gardés dans l'espace privé de l'agence ---------- */
const FIM=new Map;
const fichierM=n=>{if(!FIM.has(n))FIM.set(n,sb.storage.from(SEAU).download(n).then(bon).catch(e=>{FIM.delete(n);throw e}));return FIM.get(n)};
const urlM=async n=>{const b=await fichierM(n);return b.url??=URL.createObjectURL(b)};

/* ---------- Document rempli ---------- */
const WDC=new Map;let WDn=0;
const zoneM=(c,v,sig)=>{const st=`left:${+c.x}%;top:${+c.y}%;width:${+c.w}%;font-size:${+c.t}cqw`;if(/^sig_/.test(c.cle)){const s=sig?.(c.cle.slice(4));return s?`<span class="zn" style="${st}"><img src="${esc(s.image)}" alt="Signature de ${esc(s.nom)}"></span>`:''}
  const x=v[c.cle];return x==null||x===''?'':`<span class="zn ${c.b?'zb':''}" style="${st}">${esc(String(x))}</span>`};
function docFichier(type,ag,v,sig){const a=by('agences',ag),m=modeleDe(a?.pays||PA||'CG',type,1),s=m?.support;if(!s)return '';v={agence:a?.nom||R.nom,ville:a?.ville||R.ville,date:courte(today()),...v};
  if(s.genre==='pages'){const couche=(s.pages[0]?.r||1.414)<1;return `<style media="print">@page{margin:0;size:A4 ${couche?'landscape':'portrait'}}</style>${s.pages.map((p,i)=>`<article class="papier fond" style="--r:${+p.r}"><img class="fdi" data-mfic="${esc(p.f)}" alt="Page ${i+1} de ${esc(s.nom)}">${(m.champs||[]).filter(c=>c.p===i).map(c=>zoneM(c,v,sig)).join('')}</article>`).join('')}`}
  const k=JSON.stringify([s.fichiers[0],m.champs,v]);if(!WDC.has(k)){if(WDC.size>8)WDC.delete(WDC.keys().next().value);WDC.set(k,{id:'w'+ ++WDn,f:s.fichiers[0],type,champs:m.champs||[],v,nom:s.nom})}
  return `<div class="papier wd" data-mword="${WDC.get(k).id}"><p class="m" role="status">Préparation du document…</p></div>`}
async function monteDocs(){
  for(const i of document.querySelectorAll('img[data-mfic]:not([src])'))urlM(i.dataset.mfic).then(u=>i.src=u).catch(()=>{if(i.dataset.ko)return;i.dataset.ko=1;i.insertAdjacentHTML('afterend','<p class="err fdr" role="alert">Le fichier du modèle n\'a pas pu être ouvert. Vérifiez votre connexion et rechargez la page.</p>')});
  for(const h of document.querySelectorAll('[data-mword]:not([data-fait])')){h.dataset.fait=1;const o=[...WDC.values()].find(o=>o.id===h.dataset.mword);if(!o)continue;
    try{o.pret??=fichierM(o.f).then(b=>remplitWord(b,o.type,o.champs,o.v)).then(r=>o.blob=r.blob);const b=await o.pret;if(!h.isConnected)continue;const e=document.createElement('div');e.className='wdp';h.replaceChildren(e);await montreWord(b,e);ajuste(e)}
    catch(x){delete o.pret;h.innerHTML=`<p class="err" role="alert">${esc(x?.txt||'Le fichier du modèle n\'a pas pu être ouvert. Vérifiez votre connexion et rechargez la page.')}</p>`}}
}
new MutationObserver(()=>{if(document.querySelector('img[data-mfic]:not([src]):not([data-ko]),[data-mword]:not([data-fait])'))monteDocs()}).observe($('view'),{childList:true,subtree:true});
const btWord=()=>`<button class="btn" data-act="mdword">${ic('entree')}Fichier Word</button>`;

const sigsDe=()=>r=>(SI[SEL]||[]).find(s=>s.role===r&&s.valide);
// Un bail ou un mandat suit le fichier ; les signatures données dans l'application s'ajoutent sur une dernière page si elles n'ont pas leur place dessus
function docSigne(type,ag,v,titre,num,ro){const m=modeleDe(by('agences',ag)?.pays||PA||'CG',type,1);if(!m)return '';const sg=sigsDe(),h=docFichier(type,ag,v,sg),mises=new Set((m.support.genre==='pages'?m.champs:[]).map(c=>c.cle)),reste=ro.filter(([r])=>sg(r)&&!mises.has('sig_'+r));
  return h+(reste.length?`<div class="sgp">${papier(titre,num,'',by('agences',ag)||D.agences[0],`<div class="ctr"><p>Signatures jointes au document ci-dessus.</p><div class="sig2">${reste.map(([r,t])=>{const s=sg(r);return `<div><small>${t}</small><img src="${esc(s.image)}" alt="Signature de ${esc(s.nom)}"><b>${esc(s.nom)}</b><small>Signé le ${courte(s.cree)}</small></div>`}).join('')}</div></div>`)}</div>`:'')}
DOCS.locations.fichier=(l,t,n,ro)=>docSigne('bail',bien(l.bienId)?.agenceId,vBail(l),t,n,ro);
DOCS.mandats.fichier=(m,t,n,ro)=>docSigne('mandat',bien(m.bienId)?.agenceId,vMandat(m),t,n,ro);
const recuFichier=m=>m.sens!=='Encaissement'?'':docFichier(m.categorie==='Loyer'?'quittance':'recu',m.agenceId,vRecu(m));

/* ---------- Écran « Modèles de documents » ---------- */
let MD=null;
const mienM=k=>BRUT.modeles.find(x=>x.pays===(PA||'CG')&&x.type===k);
const mdVif=()=>{MD.garde=true;dirty=false;draw();dirty=true};
addEventListener('hashchange',()=>{if(!/^#modeles\//.test(location.hash))MD=null});
function ouvreMD(k){const m=mienM(k),pays=PA||'CG';if(MD&&MD.k===k&&MD.pays===pays&&(dirty||MD.garde))return MD;
  return MD={k,pays,id:m?.id,mode:m?.mode||'texte',texte:m?.texte||'',s:m?.support?structuredClone(m.support):null,champs:structuredClone(m?.champs||[]),blobs:null,sel:-1,pg:0,ex:false}}
const gardeTexte=()=>{const t=$('md-t');if(t&&MD)MD.texte=t.value};
const btInfos=(l,act)=>`<div class="vars">${l.map(([k,t])=>`<button type="button" data-act="${act}" data-v="${k}">${t}</button>`).join('')}</div>`;

function editeurPages(ok){const s=MD.s,i=MD.pg=Math.min(MD.pg,s.pages.length-1),p=s.pages[i],c=MD.champs[MD.sel],ici=MD.champs.map((c,n)=>[c,n]).filter(([c])=>c.p===i);
  return `${ok?`<p class="aide">Touchez une information pour la poser sur le document, puis glissez-la à sa place.</p>${btInfos(infosDe(MD.k),'mdpose')}`:''}
  <div class="mdbar">${s.pages.length>1?`<div class="row" style="gap:8px"><button type="button" class="ico" data-act="mdpage" data-v="-1" aria-label="Page précédente" ${i?'':'disabled'}>${ic('retour')}</button><span class="num">Page ${i+1} sur ${s.pages.length}</span><button type="button" class="ico tourne" data-act="mdpage" data-v="1" aria-label="Page suivante" ${i<s.pages.length-1?'':'disabled'}>${ic('retour')}</button></div>`:''}${ok?`<div class="mdout" id="mdout">${outilsZone(c)}</div>`:''}</div>
  <div class="mdf0"><div class="papier fond edit" id="mdz" style="--r:${+p.r}"><img class="fdi" ${p.url?`src="${p.url}"`:`data-mfic="${esc(p.f)}"`} alt="Page ${i+1} de ${esc(s.nom)}" draggable="false">${ici.map(([c,n])=>zoneEd(c,n,ok)).join('')}</div></div>`}
const zoneEd=(c,n,ok)=>`<button type="button" class="zn ${c.b?'zb':''} ${/^sig_/.test(c.cle)?'zs':''}" data-zn="${n}" ${ok?'':'disabled'} aria-pressed="${n===MD.sel}" aria-label="${esc(nomInfo(MD.k,c.cle))}, flèches pour déplacer" style="left:${+c.x}%;top:${+c.y}%;width:${+c.w}%;font-size:${+c.t}cqw">${esc(/^sig_/.test(c.cle)?nomInfo(MD.k,c.cle):VEX[c.cle]||nomInfo(MD.k,c.cle))}${n===MD.sel?'<i class="pgn" data-pgn></i>':''}</button>`;
const outilsZone=c=>c?`<b class="cut">${esc(nomInfo(MD.k,c.cle))}</b>${/^sig_/.test(c.cle)?'':`<button type="button" class="btn sm" data-act="mdtaille" data-v="-1" aria-label="Texte plus petit">A−</button><button type="button" class="btn sm" data-act="mdtaille" data-v="1" aria-label="Texte plus grand">A+</button><button type="button" class="btn sm" data-act="mdblanc" aria-pressed="${!!c.b}">Fond blanc</button>`}<button type="button" class="btn sm del" data-act="mdote">Retirer</button>`:`<span class="m">${MD.champs.length?'Touchez une information posée pour la régler.':'Aucune information posée pour le moment.'}</span>`;

const editeurWord=ok=>`${ok?`<p class="aide">Les espaces à remplir sont en couleur. Touchez-en un pour choisir l'information à écrire. Les espaces laissés vides restent à remplir à la main.</p>`:''}
  <div class="mdbar"><span class="m" id="mdn" role="status">Lecture du document…</span><div class="row wrap" style="gap:8px"><button type="button" class="btn sm" data-act="mdex" aria-pressed="${MD.ex}">Voir un exemple rempli</button>${ok?`<button type="button" class="btn sm" data-act="mdrem">Remplacer un texte</button>`:''}</div></div>
  <div class="mdf0"><div class="papier wd" id="mdw"><p class="m" role="status">Préparation du document…</p></div></div>`;
let MDn=0;
async function monteWordEd(){const h=$('mdw');if(!h||!MD?.s)return;const no=++MDn,md=MD,ok=chef()||dirPays();
  try{const src=md.blobs?.[0]||await fichierM(md.s.fichiers[0]),rem=md.champs.filter(c=>c.txt);let vus=[];
    const r=md.ex?await remplitWord(src,md.k,md.champs,VEX):await traiteWord(src,md.k,rem,(n,t,c)=>{vus.push([n,t,c]);return `⟦${vus.length-1}⟧`});if(no!==MDn||!h.isConnected)return;
    const e=document.createElement('div');e.className='wdp';h.replaceChildren(e);await montreWord(r.blob,e);if(no!==MDn||!h.isConnected)return;
    if(!md.ex){const w=document.createTreeWalker(e,4),l=[];let t;while(t=w.nextNode())if(/⟦\d+⟧/.test(t.data)&&t.parentNode.nodeName!=='STYLE')l.push(t);
      for(const t of l){const f=document.createDocumentFragment();for(const x of t.data.split(/(⟦\d+⟧)/)){const m=/^⟦(\d+)⟧$/.exec(x);if(!m){f.append(x);continue}const [n,txt,c]=vus[m[1]],k=c||md.champs.find(q=>q.n===n)?.cle,b=document.createElement(c&&n==null||!ok?'span':'button');b.className='trou'+(k?' mis':'');b.textContent=k?nomInfo(md.k,k):txt.length>28?txt.slice(0,28):txt;if(b.tagName==='BUTTON'){b.type='button';b.dataset.act='mdtrou';b.dataset.n=n;b.setAttribute('aria-label',k?`Espace rempli avec ${nomInfo(md.k,k)}, changer`:'Espace à remplir, choisir')}f.append(b)}t.replaceWith(f)}}
    ajuste(e);if($('mdn')){const tot=new Set(vus.filter(x=>typeof x[0]==='number').map(x=>x[0])).size,mis=md.champs.filter(c=>c.n!=null).length;$('mdn').textContent=md.ex?'Exemple avec des informations inventées':tot?`${pl(mis,'espace rempli','espaces remplis')} sur ${tot}`:rem.length||vus.length?pl(new Set(vus.map(x=>String(x[0]??x[2]))).size,'information placée','informations placées'):'Aucun espace en pointillés trouvé. Utilisez « Remplacer un texte ».'}
  }catch(x){if(no===MDn&&h.isConnected){h.innerHTML=`<p class="err" role="alert">${esc(x?.txt||'Ce fichier n\'a pas pu être ouvert. Vérifiez votre connexion et réessayez.')}</p>`;if($('mdn'))$('mdn').textContent=''}}}

const depotM=(t,ok)=>ok?`<label class="depot" for="md-f">${ic('document')}<span><b>${t}</b><small>Word (.docx), PDF ou image. 15 Mo et 15 pages au maximum. Pour des photos, choisissez une image par page.</small></span><input id="md-f" type="file" multiple accept=".docx,.pdf,image/*" class="sr"></label><p class="m" id="md-e" role="status" hidden></p>`:'';
V.modeles=()=>{const pays=paysActif().nom,ok=chef()||dirPays();
  if(SEL&&TM[SEL]){const m=mienM(SEL),d=ouvreMD(SEL),f=d.mode==='fichier';if(f&&d.s?.genre==='word')setTimeout(monteWordEd);
    const pied=`<p class="err" id="ferr" role="alert" hidden></p><div class="df">${m&&ok?`<button type="button" class="btn del" data-act="mdsup" data-id="${esc(m.id)}">Revenir au modèle de l'application</button>`:''}${ok&&(!f||d.s)?`<button class="btn go">Enregistrer et utiliser ${f?'ce fichier':'ce texte'}</button>`:''}</div>`;
    return `<div class="stack">${barre('modeles',`${TM[SEL][0]}, ${esc(pays)}`,'')}<div class="seg mds" role="group" aria-label="Façon de faire le modèle"><button data-act="mdmode" data-v="texte" aria-pressed="${!f}">${ic('stylo')}Écrire le texte</button><button data-act="mdmode" data-v="fichier" aria-pressed="${f}">${ic('document')}Utiliser mon fichier</button></div>
    <form id="mdf" class="card pose md2 ${f?'mdl':''}" data-t="${SEL}" novalidate>${f?d.s?`<div class="mdnom"><span class="av">${ic('document')}</span><span class="grow"><b class="cut">${esc(d.s.nom)}</b><small>${d.s.genre==='word'?'Document Word':pl(d.s.pages.length,'page','pages')}</small></span>${ok?`<label class="btn sm">Changer de fichier<input id="md-f" type="file" multiple accept=".docx,.pdf,image/*" class="sr"></label>`:''}</div><p class="m aide" id="md-e" role="status" hidden></p>${d.s.genre==='word'?editeurWord(ok):editeurPages(ok)}`:ok?`<p class="aide">Votre document actuel sert de fond. L'application y écrit le nom, le loyer, les dates et les autres informations.</p><div class="mdd">${depotM('Choisir mon document',ok)}</div>`:'<p class="aide">Aucun fichier n\'est utilisé pour ce modèle.</p>'
      :`<p class="aide">Écrivez le texte du document. Touchez un mot ci-dessous pour l'insérer : il sera remplacé par la vraie valeur. Une ligne qui commence par # devient un titre.</p>${btInfos(infosDe(SEL,1),'mdvar')}<textarea id="md-t" name="t" maxlength="20000" aria-label="Texte du document" ${ok?'':'readonly'}>${esc(d.texte)}</textarea>`}${pied}</form></div>`}
  MD=null;return `<div class="head"><div><h1>Modèles de documents</h1><p>${drap(PA||'CG')} ${esc(pays)}</p></div></div><div class="grid mdg">${Object.entries(TM).map(([k,[t]])=>{const m=mienM(k);return `<a class="card mdc" href="#modeles/${k}"><span class="av">${ic('document')}</span><b>${t}</b>${m?.mode==='fichier'?pilule('Votre fichier','ok'):modeleDe(PA||'CG',k)?pilule('Votre texte','ok'):pilule('Modèle de l\'application','x')}</a>`}).join('')}</div><p class="m" style="margin-top:18px">Pour chaque modèle, écrivez votre texte ou utilisez votre propre document Word, PDF ou image. Faites relire chaque texte par un notaire ou un juriste du pays avant de l'utiliser.</p>`};

async function choisitFichier(t){const l=[...t.files],dit=x=>{const e=$('md-e');if(e){e.textContent=x;e.hidden=!x}};if(!l.length)return;ferr('');t.disabled=true;const md=MD;dit('Lecture du fichier…');
  try{const ext=f=>(f.name.split('.').pop()||'').toLowerCase(),f=l[0];if(l.some(f=>f.size>15728640))throw{txt:'Ce fichier dépasse 15 Mo.'};if(l.some(f=>ext(f)==='doc'))throw{txt:'Ce fichier est un ancien format Word. Ouvrez-le dans Word, puis enregistrez-le au format .docx.'};
    let s,b;const doc=l.find(f=>['docx','pdf'].includes(ext(f)));if(doc&&l.length>1)throw{txt:'Choisissez un seul document, ou plusieurs images.'};
    if(ext(f)==='docx'){const x=new Blob([f],{type:MIMES.docx});let lu;try{lu=await dezip(await f.arrayBuffer())}catch(e){throw e?.txt?e:{txt:'Ce fichier Word n\'a pas pu être lu. S\'il a un mot de passe, enregistrez-le sans.'}}if(!await lu('word/document.xml'))throw{txt:'Ce fichier n\'est pas un document Word .docx.'};await traiteWord(x,md.k,[],()=>null);s={genre:'word',nom:f.name.slice(0,120),fichiers:[]};b=[x]}
    else{let P;if(ext(f)==='pdf')P=await pagesPdf(f,dit);else{if(l.length>15)throw{txt:'Choisissez 15 images au maximum.'};P=[];for(const [i,x] of l.entries()){dit(`Préparation de la page ${i+1} sur ${l.length}…`);P.push(...await pagesImage(x))}}
      s={genre:'pages',nom:(l.length>1?`${l.length} images`:f.name).slice(0,120),fichiers:[],pages:P.map(p=>({r:p.r,url:URL.createObjectURL(p.blob)}))};b=P.map(p=>p.blob)}
    if(MD!==md)return;const garde=md.s?.genre===s.genre&&s.genre==='pages';Object.assign(md,{s,blobs:b,sel:-1,pg:0,ex:false,champs:garde?md.champs.filter(c=>c.p<s.pages.length):[]});mdVif()
  }catch(x){if(MD!==md)return;dit('');ferr(x?.txt||'Ce fichier n\'a pas pu être lu. Essayez-en un autre.');t.disabled=false;t.value=''}}

FSX.mdf=f=>envoiF(f,async()=>{gardeTexte();const d=MD,neufs=[];if(d.mode==='texte'&&!d.texte.trim())throw{txt:'Écrivez le texte du document.'};if(d.mode==='fichier'&&!d.champs.length&&!f.dataset.sur&&d.s.genre==='pages'){f.dataset.sur=1;throw{txt:'Aucune information n\'est posée : le document sortira tel quel. Touchez encore « Enregistrer » pour le garder ainsi.'}}
  let s=d.s;try{
    if(d.blobs&&s){const b=f.querySelector('.go');for(const [i,x] of d.blobs.entries()){b.textContent=`Envoi ${i+1} sur ${d.blobs.length}…`;const n=`${d.pays}/${crypto.randomUUID()}.${s.genre==='word'?'docx':'jpg'}`,{error}=await sb.storage.from(SEAU).upload(n,x,{contentType:x.type});if(error)throw{txt:'Le fichier n\'a pas pu être envoyé. Vérifiez votre connexion et réessayez.'};neufs.push(n)}
      s={genre:s.genre,nom:s.nom,fichiers:neufs,...(s.pages?{pages:s.pages.map((p,i)=>({f:neufs[i],r:p.r}))}:{})}}
    const id=await store.set('modeles',d.id||null,{pays:d.pays,type:d.k,mode:d.mode,texte:d.texte.trim(),support:s,champs:s?d.champs:[]});
    if(d.blobs)neufs.forEach((n,i)=>FIM.set(n,Promise.resolve(d.blobs[i])));d.id=id;MD=null;dirty=false;toast('Modèle enregistré');later()
  }catch(x){if(neufs.length)sb.storage.from(SEAU).remove(neufs).catch(()=>{});const b=f.querySelector('.go');if(b)b.textContent='Enregistrer et utiliser ce fichier';throw x}});
FSX.mdtf=f=>{const k=f.elements.k.value,n=f.dataset.n;if(n){const i=+n;MD.champs=MD.champs.filter(c=>c.n!==i);if(k)MD.champs.push({n:i,cle:k})}
  else{const t=f.elements.t.value;if(!t.trim())return ferr('Écrivez le texte à remplacer, comme dans le document.');if(!k)return ferr('Choisissez l\'information à écrire à la place.');if(!$('mdw')?.textContent.includes(t.trim()))return ferr('Ce texte n\'est pas dans le document. Recopiez-le exactement.');MD.champs=MD.champs.filter(c=>c.txt!==t.trim());MD.champs.push({txt:t.trim(),cle:k})}
  close();dirty=true;monteWordEd()};
const choixInfo=v=>champSel('mt-k','k','Information à écrire',[['',MD&&v!==undefined?'Laisser vide':'Choisir'],...infosDe(MD.k,1)],v||'','class="full"');

/* Déplacer et élargir une information, au doigt, à la souris ou au clavier */
const borne=(v,a,b)=>Math.min(b,Math.max(a,v)), arr=v=>Math.round(v*100)/100;
function choisitZone(n){MD.sel=n;MD.garde=true;for(const b of document.querySelectorAll('#mdz [data-zn]')){const s=+b.dataset.zn===n;b.setAttribute('aria-pressed',s);b.querySelector('.pgn')?.remove();if(s)b.insertAdjacentHTML('beforeend','<i class="pgn" data-pgn></i>')}if($('mdout'))$('mdout').innerHTML=outilsZone(MD.champs[n])}
const metZone=(b,c)=>{b.style.left=c.x+'%';b.style.top=c.y+'%';b.style.width=c.w+'%';b.style.fontSize=c.t+'cqw';b.classList.toggle('zb',!!c.b)};
let GL=null;
$('view').addEventListener('pointerdown',e=>{const b=e.target.closest?.('#mdz [data-zn]');if(!b||b.disabled||e.button)return;const n=+b.dataset.zn,c=MD.champs[n],l=!!e.target.closest('[data-pgn]');if(MD.sel!==n)choisitZone(n);const z=$('mdz').getBoundingClientRect();GL={b,c,l,x:e.clientX,y:e.clientY,x0:c.x,y0:c.y,w0:c.w,W:z.width,H:z.height};b.setPointerCapture(e.pointerId);b.focus({preventScroll:true});e.preventDefault()});
$('view').addEventListener('pointermove',e=>{if(!GL)return;const {c}=GL,dx=(e.clientX-GL.x)/GL.W*100,dy=(e.clientY-GL.y)/GL.H*100;if(Math.abs(e.clientX-GL.x)+Math.abs(e.clientY-GL.y)>2)dirty=true;if(GL.l)c.w=arr(borne(GL.w0+dx,4,100-c.x));else{c.x=arr(borne(GL.x0+dx,0,100-Math.min(c.w,96)));c.y=arr(borne(GL.y0+dy,0,98))}metZone(GL.b,c)});
for(const t of['pointerup','pointercancel'])$('view').addEventListener(t,()=>{GL=null});
$('view').addEventListener('focusin',e=>{const b=e.target.closest?.('#mdz [data-zn]');if(b&&MD&&MD.sel!==+b.dataset.zn)choisitZone(+b.dataset.zn)});
$('view').addEventListener('keydown',e=>{const b=e.target.closest?.('#mdz [data-zn]');if(!b||b.disabled)return;const c=MD.champs[+b.dataset.zn],d={ArrowLeft:[-1,0],ArrowRight:[1,0],ArrowUp:[0,-1],ArrowDown:[0,1]}[e.key];if(['Delete','Backspace'].includes(e.key)){e.preventDefault();return A.mdote()}if(!d)return;e.preventDefault();const p=e.shiftKey?2:.25;if(e.altKey)c.w=arr(borne(c.w+d[0]*p,4,100-c.x));else{c.x=arr(borne(c.x+d[0]*p,0,100-Math.min(c.w,96)));c.y=arr(borne(c.y+d[1]*p,0,98))}dirty=true;metZone(b,c)});
document.addEventListener('change',e=>{if(e.target.id==='md-f')choisitFichier(e.target)});

Object.assign(A,{
mdmode(e){if(MD.mode===e.dataset.v)return;gardeTexte();MD.mode=e.dataset.v;const d=dirty;MD.garde=true;dirty=false;draw();dirty=d},
mdpose(e){const k=e.dataset.v,s=/^sig_/.test(k),z=$('mdz').getBoundingClientRect(),n=MD.champs.filter(c=>c.p===MD.pg).length;if(MD.champs.length>=300)return toast('Ce document a déjà 300 informations.');
  // Au milieu de ce que l'on voit du document, un peu décalé pour ne pas cacher la précédente
  const y=borne((innerHeight*.5-z.top)/z.height*100+(n%5)*3,2,92);MD.champs.push({p:MD.pg,x:30+(n%5)*2,y:arr(y),w:s?24:Math.min(44,12+String(VEX[k]||'').length*1.1),t:1.9,cle:k});MD.sel=MD.champs.length-1;mdVif();document.querySelector(`[data-zn="${MD.sel}"]`)?.focus({preventScroll:true})},
mdpage(e){MD.pg+=+e.dataset.v;MD.sel=-1;const d=dirty;MD.garde=true;dirty=false;draw();dirty=d;document.querySelector('.mdbar')?.scrollIntoView({block:'nearest'})},
mdtaille(e){const c=MD.champs[MD.sel];if(!c)return;c.t=arr(borne(c.t+ +e.dataset.v*.15,.8,6));dirty=true;metZone(document.querySelector(`[data-zn="${MD.sel}"]`),c)},
mdblanc(e){const c=MD.champs[MD.sel];if(!c)return;c.b=c.b?0:1;dirty=true;metZone(document.querySelector(`[data-zn="${MD.sel}"]`),c);e.setAttribute('aria-pressed',!!c.b)},
mdote(){if(MD.sel<0)return;MD.champs.splice(MD.sel,1);MD.sel=-1;mdVif()},
mdtrou(e){const n=e.dataset.n;if(n[0]==='t'){const c=MD.champs.filter(c=>c.txt)[+n.slice(1)];return A.mdrem(null,c)}const c=MD.champs.find(c=>c.n===+n);boite('mdtf','Que faut-il écrire ici ?',choixInfo(c?.cle||null),'Valider');$('mdtf').dataset.n=n},
mdrem(e,c){const s=c?'':String(getSelection()).trim();boite('mdtf','Remplacer un texte',`<label class="full" for="mt-t">Texte du document, écrit exactement pareil<input id="mt-t" name="t" maxlength="160" autocomplete="off" value="${esc(c?.txt||s.slice(0,160))}" ${c?'readonly':''}></label>${choixInfo(c?.cle)}<p class="m full">Il sera remplacé partout dans le document. Exemple : le nom de l'ancien locataire.</p>`,'Valider');if(c)$('mdtf').querySelector('.df').insertAdjacentHTML('afterbegin',`<button type="button" class="btn del" data-act="mdremx" data-v="${esc(c.txt)}">Ne plus remplacer</button>`)},
mdremx(e){MD.champs=MD.champs.filter(c=>c.txt!==e.dataset.v);close();dirty=true;monteWordEd()},
mdex(e){MD.ex=!MD.ex;e.setAttribute('aria-pressed',MD.ex);monteWordEd()},
async mdsup(e){await deux2(e,async()=>{await store.del('modeles',e.dataset.id);MD=null;dirty=false;toast('Le modèle de l\'application est de nouveau utilisé')})},
async mdword(e){const o=[...WDC.values()].find(o=>o.id===document.querySelector('[data-mword]')?.dataset.mword);if(!o)return;e.disabled=true;try{await o.pret;telecharge(o.blob,o.nom.replace(/\.docx$/i,'')+' rempli.docx')}catch{toast('Le document n\'est pas encore prêt. Réessayez.')}e.disabled=false},
// L'impression attend que le fond du document soit affiché
async imprimer(){const l=[...document.querySelectorAll('.fdi')];if(document.querySelector('[data-mword] [role=status]')||l.some(i=>!i.complete||!i.src)){toast('Préparation du document…');for(let k=0;k<60&&(document.querySelector('[data-mword] [role=status]')||l.some(i=>!i.complete||!i.src));k++)await new Promise(r=>setTimeout(r,250))}
  const w=[...document.querySelectorAll('.wdp')];w.forEach(e=>e.style.zoom=1);print();setTimeout(()=>w.forEach(ajuste),500)}
});
addEventListener('beforeprint',()=>document.querySelectorAll('.wdp').forEach(e=>e.style.zoom=1));addEventListener('afterprint',()=>document.querySelectorAll('.wdp').forEach(ajuste));
