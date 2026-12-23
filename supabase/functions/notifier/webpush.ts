// Notifications web chiffrées (RFC 8291 et RFC 8292) avec les outils standard, sans bibliothèque.
const T = new TextEncoder();
export const b64 = (b: ArrayBuffer | Uint8Array) => btoa(String.fromCharCode(...new Uint8Array(b))).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
export const oct = (s: string) => Uint8Array.from(atob(s.replace(/-/g, "+").replace(/_/g, "/")), (c) => c.charCodeAt(0));
const joint = (...l: Uint8Array[]) => { const r = new Uint8Array(l.reduce((n, x) => n + x.length, 0)); let i = 0; for (const x of l) { r.set(x, i); i += x.length; } return r; };
const EC = { name: "ECDH", namedCurve: "P-256" }, DS = { name: "ECDSA", namedCurve: "P-256" };

export async function nouvellesCles() {
  const k = await crypto.subtle.generateKey(DS, true, ["sign", "verify"]) as CryptoKeyPair;
  return { publique: b64(await crypto.subtle.exportKey("raw", k.publicKey)), privee: JSON.stringify(await crypto.subtle.exportKey("jwk", k.privateKey)) };
}
async function hkdf(sel: Uint8Array, ikm: Uint8Array, info: Uint8Array, n: number) {
  const k = await crypto.subtle.importKey("raw", ikm, "HKDF", false, ["deriveBits"]);
  return new Uint8Array(await crypto.subtle.deriveBits({ name: "HKDF", hash: "SHA-256", salt: sel, info }, k, n * 8));
}
export async function chiffre(texte: string, p256dh: string, auth: string) {
  const eux = oct(p256dh), moi = await crypto.subtle.generateKey(EC, true, ["deriveBits"]) as CryptoKeyPair, pub = new Uint8Array(await crypto.subtle.exportKey("raw", moi.publicKey));
  const secret = new Uint8Array(await crypto.subtle.deriveBits({ name: "ECDH", public: await crypto.subtle.importKey("raw", eux, EC, false, []) }, moi.privateKey, 256));
  const ikm = await hkdf(oct(auth), secret, joint(T.encode("WebPush: info\0"), eux, pub), 32), sel = crypto.getRandomValues(new Uint8Array(16));
  const cle = await crypto.subtle.importKey("raw", await hkdf(sel, ikm, T.encode("Content-Encoding: aes128gcm\0"), 16), "AES-GCM", false, ["encrypt"]);
  const iv = await hkdf(sel, ikm, T.encode("Content-Encoding: nonce\0"), 12);
  const corps = new Uint8Array(await crypto.subtle.encrypt({ name: "AES-GCM", iv }, cle, joint(T.encode(texte), new Uint8Array([2]))));
  return joint(sel, new Uint8Array([0, 0, 16, 0, pub.length]), pub, corps);
}
export async function entete(adresse: string, publique: string, privee: string, contact: string) {
  const tete = b64(T.encode(JSON.stringify({ typ: "JWT", alg: "ES256" }))), corps = b64(T.encode(JSON.stringify({ aud: new URL(adresse).origin, exp: Math.floor(Date.now() / 1000) + 43200, sub: contact })));
  const k = await crypto.subtle.importKey("jwk", JSON.parse(privee), DS, false, ["sign"]);
  return `vapid t=${tete}.${corps}.${b64(await crypto.subtle.sign({ name: "ECDSA", hash: "SHA-256" }, k, T.encode(`${tete}.${corps}`)))}, k=${publique}`;
}
// Seuls les services de notification connus des navigateurs sont contactés
export const connu = (a: string) => {
  try { const u = new URL(a); return u.protocol === "https:" && !u.port && /(^|\.)(googleapis\.com|push\.apple\.com|push\.services\.mozilla\.com|notify\.windows\.com)$/.test(u.hostname); } catch { return false; }
};
