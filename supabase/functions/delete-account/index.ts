import { createClient } from "npm:@supabase/supabase-js@2";
import { revokeApple } from "./apple.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

// Turns a public URL (or a stored path) into the object path inside `bucket`.
function toBucketPath(
  value: string | null | undefined,
  bucket: string,
): string | null {
  if (!value) return null;

  let path = value.trim();
  const marker = `/object/public/${bucket}/`;
  const index = path.indexOf(marker);

  if (index !== -1) {
    path = path.substring(index + marker.length);
  } else if (path.startsWith("http")) {
    return null;
  }

  path = decodeURIComponent(path.split("?")[0]).replace(/^\/+/, "");
  if (path.startsWith(`${bucket}/`)) path = path.substring(bucket.length + 1);

  return path || null;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) return json({ error: "Missing authorization" }, 401);

    const token = authHeader.replace("Bearer ", "");

    // Service role client (bypasses RLS)
    const supabaseAdmin = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
    );

    // Verify who is asking
    const {
      data: { user },
      error: userError,
    } = await supabaseAdmin.auth.getUser(token);

    if (userError || !user) return json({ error: "Invalid token" }, 401);

    // Only sent by accounts that use Sign in with Apple. Older apps send no body.
    const appleCode = (await req.json().catch(() => null))?.apple_code;

    // -------------------------------------------------------------
    // DELETE THE AVATAR FILE(S) BEFORE THE USER DISAPPEARS
    // -------------------------------------------------------------

    try {
      const { data: profile } = await supabaseAdmin
        .from("profiles")
        .select("avatar_url")
        .eq("id", user.id)
        .maybeSingle();

      const paths = new Set<string>();

      const fromUrl = toBucketPath(profile?.avatar_url, "avatars");
      if (fromUrl) paths.add(fromUrl);

      // Also catch any file named after the user id (e.g. <id>.jpg, <id>.png)
      const { data: found, error: listError } = await supabaseAdmin.storage
        .from("avatars")
        .list("", { search: user.id, limit: 100 });

      if (listError) console.error("AVATAR LIST ERROR:", listError);

      for (const file of found ?? []) {
        if (file.name.startsWith(user.id)) paths.add(file.name);
      }

      if (paths.size > 0) {
        const { data: removed, error: removeError } = await supabaseAdmin
          .storage
          .from("avatars")
          .remove([...paths]);

        if (removeError) {
          console.error("AVATAR REMOVE ERROR:", removeError);
        } else {
          console.log(
            `REMOVED from avatars: ${removed?.length ?? 0}/${paths.size}`,
            removed?.map((f) => f.name),
          );
        }
      }
    } catch (storageError) {
      // Never block account deletion because of a leftover file
      console.error("AVATAR CLEANUP ERROR:", storageError);
    }

    // -------------------------------------------------------------
    // DELETE THE USER
    // -------------------------------------------------------------

    const { error: deleteError } = await supabaseAdmin.auth.admin.deleteUser(
      user.id,
    );

    if (deleteError) throw deleteError;

    // -------------------------------------------------------------
    // GIVE UP OUR ACCESS TO THEIR APPLE ACCOUNT
    // -------------------------------------------------------------

    const appleId = user.identities
      ?.find((i) => i.provider === "apple")?.identity_data?.sub;
    if (typeof appleCode === "string" && appleCode && appleId) {
      try {
        await revokeApple(appleCode, appleId, (name) => Deno.env.get(name));
      } catch (appleError) {
        // The account is gone, which matters most. The person can still remove
        // the app in their Apple settings.
        console.error("APPLE REVOKE ERROR:", appleError);
      }
    }

    return json({ success: true });
  } catch (error) {
    return json(
      { error: error instanceof Error ? error.message : "Unexpected error" },
      400,
    );
  }
});
