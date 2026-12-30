// Apple wants an app to give up its access to someone's Apple account when they
// delete theirs. The app sends a fresh code from Apple; here it is traded for a
// token, and that token is revoked.
//
// It needs three secrets (Supabase > Edge Functions > Secrets):
//   APPLE_TEAM_ID      Apple Developer > Membership details
//   APPLE_KEY_ID       the id of a key with "Sign in with Apple" ticked
//   APPLE_PRIVATE_KEY  the text inside that key's .p8 file
const CLIENT_ID = "com.deerbookclub.app";
const APPLE = "https://appleid.apple.com";

const base64url = (data: ArrayBuffer | Uint8Array | string) => {
  const bytes = typeof data === "string"
    ? new TextEncoder().encode(data)
    : new Uint8Array(data);
  return btoa(String.fromCharCode(...bytes))
    .replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
};

/** Proves to Apple that this is us: a short-lived token signed with our key. */
export async function clientSecret(
  teamId: string,
  keyId: string,
  privateKey: string,
): Promise<string> {
  const der = privateKey.replaceAll("\\n", "\n")
    .replace(/-----[^-]+-----/g, "").replace(/\s/g, "");
  const key = await crypto.subtle.importKey(
    "pkcs8",
    Uint8Array.from(atob(der), (c) => c.charCodeAt(0)),
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["sign"],
  );
  const now = Math.floor(Date.now() / 1000);
  const body = base64url(JSON.stringify({ alg: "ES256", kid: keyId })) + "." +
    base64url(JSON.stringify({
      iss: teamId,
      iat: now,
      exp: now + 300,
      aud: APPLE,
      sub: CLIENT_ID,
    }));
  const signature = await crypto.subtle.sign(
    { name: "ECDSA", hash: "SHA-256" },
    key,
    new TextEncoder().encode(body),
  );
  return `${body}.${base64url(signature)}`;
}

/** Gives up our access. `appleId` is who the deleted account belongs to. */
export async function revokeApple(
  code: string,
  appleId: string,
  env: (name: string) => string | undefined,
): Promise<void> {
  const teamId = env("APPLE_TEAM_ID");
  const keyId = env("APPLE_KEY_ID");
  const privateKey = env("APPLE_PRIVATE_KEY");
  if (!teamId || !keyId || !privateKey) {
    throw new Error("the APPLE_ secrets are missing");
  }
  const secret = await clientSecret(teamId, keyId, privateKey);

  const ask = async (path: string, fields: Record<string, string>) => {
    const res = await fetch(`${APPLE}/auth/${path}`, {
      method: "POST",
      body: new URLSearchParams({
        client_id: CLIENT_ID,
        client_secret: secret,
        ...fields,
      }),
    });
    const text = await res.text();
    if (!res.ok) throw new Error(`Apple ${path}: ${res.status} ${text}`);
    return text;
  };

  const tokens = JSON.parse(
    await ask("token", { grant_type: "authorization_code", code }),
  );

  // The phone may be signed in to someone else's Apple account.
  const claims = JSON.parse(
    atob(tokens.id_token.split(".")[1].replaceAll("-", "+").replaceAll("_", "/")),
  );
  if (claims.sub !== appleId) throw new Error("a different Apple account");

  await ask("revoke", {
    token: tokens.refresh_token,
    token_type_hint: "refresh_token",
  });
}
