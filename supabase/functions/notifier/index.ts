// Envoie les notifications aux téléphones. « cle » donne la clé publique ; « envoyer » exige le secret connu de la base seule.
import { createClient } from "npm:@supabase/supabase-js@2.86.0";
import { chiffre, connu, entete, nouvellesCles } from "./webpush.ts";

const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
  auth: { persistSession: false, autoRefreshToken: false },
});
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const rep = (b: unknown, status = 200) => new Response(JSON.stringify(b), { status, headers: { ...cors, "Content-Type": "application/json" } });
type Envoi = { id: number; titre: string; texte: string; lien: string; adresse: string; p256dh: string; auth: string };

// Une copie complète par jour, compressée, dans un espace que seule la direction peut lire. Les copies de plus de 30 jours sont effacées.
async function copie(secret: string) {
  const { data, error } = await admin.rpc("copie_base", { p_secret: secret });
  if (error) throw error;
  if (!data) return false;
  const texte = JSON.stringify(data), nom = `${data.jour}.json.gz`;
  const gz = new Uint8Array(await new Response(new Blob([texte]).stream().pipeThrough(new CompressionStream("gzip"))).arrayBuffer());
  const envoi = await admin.storage.from("sauvegardes").upload(nom, gz, { contentType: "application/gzip", upsert: true });
  if (envoi.error) throw envoi.error;
  const detail = Object.fromEntries(Object.entries(data.tables as Record<string, unknown[]>).map(([t, l]) => [t, l.length]));
  const fin = await admin.rpc("copie_faite", { p_secret: secret, p_jour: data.jour, p_nom: nom, p_taille: gz.length, p_detail: detail });
  if (fin.error) throw fin.error;
  if ((fin.data ?? []).length) await admin.storage.from("sauvegardes").remove(fin.data);
  return true;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  try {
    const { action } = await req.json().catch(() => ({}));
    if (action === "cle") {
      const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer /, "");
      const { data: qui } = await admin.auth.getUser(jwt);
      if (!qui?.user) return rep({ erreur: "Reconnectez-vous." }, 401);
      // Les clés sont créées une seule fois ; la base garde les premières
      const k = await nouvellesCles();
      const { data, error } = await admin.rpc("push_cles", { p_public: k.publique, p_prive: k.privee });
      if (error) throw error;
      return rep({ cle: data });
    }
    if (action === "envoyer") {
      const { data, error } = await admin.rpc("push_lot", { p_secret: req.headers.get("x-secret") ?? "" });
      if (error || !data) return rep({ erreur: "Refusé." }, 403);
      const contact = Deno.env.get("PUSH_CONTACT") ?? "https://nby-immo.vercel.app";
      let envoyes = 0;
      const lot = (data.lot ?? []) as Envoi[];
      if (data.public && data.prive) for (let i = 0; i < lot.length; i += 20) await Promise.all(lot.slice(i, i + 20).map(async (n) => {
        try {
          if (!connu(n.adresse)) return await admin.rpc("push_mort", { p_adresse: n.adresse });
          const corps = await chiffre(JSON.stringify({ id: n.id, titre: n.titre, texte: n.texte, lien: n.lien }), n.p256dh, n.auth);
          const r = await fetch(n.adresse, {
            method: "POST", body: corps, redirect: "manual", signal: AbortSignal.timeout(10000),
            headers: { Authorization: await entete(n.adresse, data.public, data.prive, contact), "Content-Encoding": "aes128gcm", "Content-Type": "application/octet-stream", TTL: "86400", Urgency: "high" },
          });
          if (r.status === 404 || r.status === 410) await admin.rpc("push_mort", { p_adresse: n.adresse });
          else if (r.ok) envoyes++;
          else console.error("envoi", r.status);
        } catch (e) { console.error("envoi", (e as Error).message); }
      }));
      // Fichiers des fiches effacées pour de bon
      const par: Record<string, string[]> = {};
      for (const f of data.fichiers ?? []) (par[f.seau] ??= []).push(f.nom);
      for (const [seau, noms] of Object.entries(par)) await admin.storage.from(seau).remove(noms);
      return rep({ envoyes, copie: await copie(req.headers.get("x-secret") ?? "").catch((e) => { console.error("copie", e.message); return false; }) });
    }
    return rep({ erreur: "Action inconnue." }, 400);
  } catch (e) {
    console.error(e);
    return rep({ erreur: "Erreur inattendue." }, 500);
  }
});
