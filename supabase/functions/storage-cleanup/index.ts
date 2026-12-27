import { createClient } from "npm:@supabase/supabase-js@2";

// Removes the files that public.unused_files() lists: files older than an hour
// that nothing in the database points to. A cron job calls this every hour.
//
// It is deployed without JWT verification so the cron job needs no secret.
// That is safe because it ignores its input: calling it can only remove files
// that were about to be removed anyway.

const PAGE = 1000;
const BATCH = 100;

Deno.serve(async () => {
  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  try {
    const { data, error } = await admin.rpc("unused_files", { p_limit: PAGE });
    if (error) throw error;

    const byBucket = new Map<string, string[]>();
    for (const { bucket, path } of data as { bucket: string; path: string }[]) {
      byBucket.set(bucket, [...(byBucket.get(bucket) ?? []), path]);
    }

    let removed = 0;
    for (const [bucket, paths] of byBucket) {
      for (let i = 0; i < paths.length; i += BATCH) {
        const { data: gone, error } = await admin.storage
          .from(bucket)
          .remove(paths.slice(i, i + BATCH));
        if (error) throw error;
        removed += gone.length;
      }
      console.log(`${bucket}: ${paths.join(", ")}`);
    }

    // anything past PAGE waits for the next run
    return Response.json({ removed });
  } catch (error) {
    console.error("STORAGE CLEANUP ERROR:", error);
    return Response.json({ error: "Cleanup failed" }, { status: 500 });
  }
});
