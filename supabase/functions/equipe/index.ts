// Gestion des comptes de l'agence. La fonction vérifie elle-même l'appelant :
// « activer » exige le code à usage unique, les autres actions un compte autorisé à gérer les accès.
import { createClient } from "npm:@supabase/supabase-js@2.86.0";

const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
  auth: { persistSession: false, autoRefreshToken: false },
});
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const rep = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });
class Refus extends Error {
  constructor(message: string, public status = 400) { super(message); }
}
const texte = (v: unknown, max = 200) => (typeof v === "string" ? v.trim().slice(0, max) : "");
const sha = async (s: string) =>
  [...new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(s)))]
    .map((b) => b.toString(16).padStart(2, "0")).join("");
const provisoire = () => {
  const a = "abcdefghjkmnpqrstuvwxyz23456789";
  return [...crypto.getRandomValues(new Uint8Array(14))].map((b) => a[b % a.length]).join("");
};

async function creer(email: string, nom: string, password: string, role: string, plus: Record<string, unknown> = {}) {
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new Refus("Adresse email invalide.");
  if (!nom) throw new Refus("Indiquez un nom.");
  const { data, error } = await admin.auth.admin.createUser({ email, password, email_confirm: true });
  if (error) throw new Refus(error.code === "email_exists" ? "Un compte existe déjà avec cet email." : "Le compte n'a pas pu être créé.");
  const { error: e2 } = await admin.from("membres").insert({ user_id: data.user.id, email, nom, role, ...plus });
  if (e2) {
    await admin.auth.admin.deleteUser(data.user.id);
    throw new Refus("Le compte n'a pas pu être créé.", 500);
  }
  return data.user.id;
}

// Les contrôles se font dans la base, avec l'identité de l'appelant : une seule règle, au même endroit.
async function controle(req: Request, fn: string, args: Record<string, unknown>) {
  const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer /, "");
  const { data } = await admin.auth.getUser(jwt);
  if (!data?.user) throw new Refus("Reconnectez-vous.", 401);
  const lui = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: `Bearer ${jwt}` } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { error } = await lui.rpc(fn, args);
  if (error) throw new Refus(error.code === "P0001" ? error.message : "Vous n'avez pas ce droit.", 403);
  return data.user.id;
}

// Note l'action dans le journal d'audit ; un échec ici n'annule pas l'action
async function trace(req: Request, acteur: string, action: string, nom: string, role: string, agence: string | null) {
  const h = req.headers;
  const { error } = await admin.rpc("trace_compte", {
    p_acteur: acteur, p_action: action, p_nom: nom, p_role: role, p_agence: agence,
    p_ip: h.get("cf-connecting-ip") ?? (h.get("x-forwarded-for") ?? "").split(",")[0].trim(), p_appareil: h.get("user-agent") ?? "",
  });
  if (error) console.error("journal d'audit", error.message);
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  try {
    const b = await req.json().catch(() => ({}));
    const email = texte(b.email).toLowerCase(), nom = texte(b.nom, 80);

    if (b.action === "activer") {
      const password = typeof b.password === "string" ? b.password : "";
      if (password.length < 10) throw new Refus("Le mot de passe doit contenir au moins 10 caractères.");
      const empreinte = await sha(texte(b.code));
      // La suppression consomme le code : deux demandes simultanées ne peuvent pas l'utiliser.
      const { data } = await admin.from("activation").delete().eq("empreinte", empreinte).select();
      if (!data?.length) throw new Refus("Code d'activation invalide ou déjà utilisé.", 403);
      try {
        await creer(email, nom, password, "responsable");
      } catch (e) {
        await admin.from("activation").insert({ empreinte });
        throw e;
      }
      await admin.from("reglages").update({ responsable: nom }).eq("id", "agence");
      return rep({ ok: true });
    }

    if (b.action === "ajouter") {
      const role = texte(b.role), agence = texte(b.agence), client = texte(b.client) || null, employe = texte(b.employe) || null;
      const portee = texte(b.portee) || "agence", fonction = client ? "" : texte(b.fonction, 80);
      // Droits module par module : seules les lettres l, c, m et s sont gardées
      const droits = Object.fromEntries(Object.entries(b.droits && typeof b.droits === "object" ? b.droits : {}).slice(0, 40)
        .filter(([k, v]) => /^[a-z]{2,20}$/.test(k) && /^[lcms]{1,4}$/.test(String(v))));
      const acteur = await controle(req, "verifier_creation", { p_role: role, p_agence: agence, p_client: client, p_employe: employe, p_portee: portee });
      // L'employé choisi est relié au compte par son email
      if (employe) await admin.from("employes").update({ email }).eq("id", employe);
      const motdepasse = provisoire();
      const cree = await creer(email, nom, motdepasse, role, { agence_id: agence, client_id: client, portee: role === "client" ? "agence" : portee, droits: role === "standard" ? droits : {} });
      // La fonction occupée est distincte du rôle dans l'application
      if (fonction) await admin.from("employes").update({ fonction }).eq("user_id", cree);
      await trace(req, acteur, "compte_cree", nom, role, agence);
      return rep({ motdepasse });
    }
    const id = texte(b.id);
    const acteur = await controle(req, "verifier_gestion", { p_user: id });
    const { data: cible } = await admin.from("membres").select("nom, role, agence_id").eq("user_id", id).single();
    const note = (action: string) => trace(req, acteur, action, cible?.nom ?? "", cible?.role ?? "", cible?.agence_id ?? null);
    if (b.action === "retirer") {
      const { data: photos } = await admin.storage.from("avatars").list(id);
      if (photos?.length) await admin.storage.from("avatars").remove(photos.map((p) => `${id}/${p.name}`));
      const { error } = await admin.auth.admin.deleteUser(id);
      if (error) throw new Refus("Le compte n'a pas pu être retiré.", 500);
      await note("compte_retire");
      return rep({ ok: true });
    }
    if (b.action === "reinitialiser") {
      const motdepasse = provisoire();
      const { error } = await admin.auth.admin.updateUserById(id, { password: motdepasse });
      if (error) throw new Refus("Le mot de passe n'a pas pu être changé.", 500);
      await note("mot_de_passe");
      return rep({ motdepasse });
    }
    // Téléphone perdu : la personne se reconnecte avec son mot de passe, puis réactive la double vérification
    if (b.action === "double_retirer") {
      const { data, error } = await admin.auth.admin.mfa.listFactors({ userId: id });
      if (error) throw new Refus("La double vérification n'a pas pu être retirée.", 500);
      if (!data.factors.length) throw new Refus("Cette personne n'utilise pas la double vérification.");
      for (const f of data.factors) {
        const { error: e2 } = await admin.auth.admin.mfa.deleteFactor({ userId: id, id: f.id });
        if (e2) throw new Refus("La double vérification n'a pas pu être retirée.", 500);
      }
      await note("double_retiree");
      return rep({ ok: true });
    }
    throw new Refus("Action inconnue.");
  } catch (e) {
    if (e instanceof Refus) return rep({ erreur: e.message }, e.status);
    console.error(e);
    return rep({ erreur: "Erreur inattendue. Réessayez." }, 500);
  }
});
