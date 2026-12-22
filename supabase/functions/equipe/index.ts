// Gestion des comptes de l'agence. La fonction vérifie elle-même l'appelant :
// « activer » exige le code à usage unique, les autres actions un compte responsable.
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

async function creer(email: string, nom: string, password: string, role: string) {
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new Refus("Adresse email invalide.");
  if (!nom) throw new Refus("Indiquez un nom.");
  const { data, error } = await admin.auth.admin.createUser({ email, password, email_confirm: true });
  if (error) throw new Refus(error.code === "email_exists" ? "Un compte existe déjà avec cet email." : "Le compte n'a pas pu être créé.");
  const { error: e2 } = await admin.from("membres").insert({ user_id: data.user.id, email, nom, role });
  if (e2) {
    await admin.auth.admin.deleteUser(data.user.id);
    throw new Refus("Le compte n'a pas pu être créé.", 500);
  }
}

async function responsable(req: Request) {
  const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer /, "");
  const { data } = await admin.auth.getUser(jwt);
  if (!data?.user) throw new Refus("Reconnectez-vous.", 401);
  const { data: m } = await admin.from("membres").select("role").eq("user_id", data.user.id).maybeSingle();
  if (m?.role !== "responsable") throw new Refus("Réservé au responsable de l'agence.", 403);
  return data.user.id;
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

    const moi = await responsable(req);
    if (b.action === "ajouter") {
      const motdepasse = provisoire();
      await creer(email, nom, motdepasse, b.role === "gestionnaire" ? "gestionnaire" : "agent");
      return rep({ motdepasse });
    }
    const id = texte(b.id);
    const { data: cible } = await admin.from("membres").select("user_id").eq("user_id", id).maybeSingle();
    if (!cible || id === moi) throw new Refus("Membre introuvable.");
    if (b.action === "role") {
      if (!["responsable", "gestionnaire", "agent"].includes(b.role)) throw new Refus("Rôle inconnu.");
      const { error } = await admin.from("membres").update({ role: b.role }).eq("user_id", id);
      if (error) throw new Refus("Le rôle n'a pas pu être changé.", 500);
      return rep({ ok: true });
    }
    if (b.action === "retirer") {
      const { error } = await admin.auth.admin.deleteUser(id);
      if (error) throw new Refus("Le compte n'a pas pu être retiré.", 500);
      return rep({ ok: true });
    }
    if (b.action === "reinitialiser") {
      const motdepasse = provisoire();
      const { error } = await admin.auth.admin.updateUserById(id, { password: motdepasse });
      if (error) throw new Refus("Le mot de passe n'a pas pu être changé.", 500);
      return rep({ motdepasse });
    }
    throw new Refus("Action inconnue.");
  } catch (e) {
    if (e instanceof Refus) return rep({ erreur: e.message }, e.status);
    console.error(e);
    return rep({ erreur: "Erreur inattendue. Réessayez." }, 500);
  }
});
