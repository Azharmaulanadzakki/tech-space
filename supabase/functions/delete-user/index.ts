import { SignJWT, importPKCS8 } from "npm:jose@5";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function requiredEnv(name: string): string {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`Secret ${name} belum diatur.`);
  return value;
}

async function googleAccessToken(): Promise<string> {
  const clientEmail = requiredEnv("FIREBASE_CLIENT_EMAIL");
  const privateKey = requiredEnv("FIREBASE_PRIVATE_KEY").replace(/\\n/g, "\n");
  const key = await importPKCS8(privateKey, "RS256");
  const now = Math.floor(Date.now() / 1000);

  const assertion = await new SignJWT({
    scope:
      "https://www.googleapis.com/auth/identitytoolkit " +
      "https://www.googleapis.com/auth/datastore",
  })
    .setProtectedHeader({ alg: "RS256", typ: "JWT" })
    .setIssuer(clientEmail)
    .setAudience("https://oauth2.googleapis.com/token")
    .setIssuedAt(now)
    .setExpirationTime(now + 3600)
    .sign(key);

  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });

  const data = await response.json();
  if (!response.ok || !data.access_token) {
    throw new Error("Gagal mendapatkan akses Google service account.");
  }
  return data.access_token as string;
}

async function verifyFirebaseToken(idToken: string): Promise<string> {
  const apiKey = requiredEnv("FIREBASE_WEB_API_KEY");
  const response = await fetch(
    `https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=${apiKey}`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ idToken }),
    },
  );
  const data = await response.json();
  const uid = data?.users?.[0]?.localId;
  if (!response.ok || typeof uid !== "string" || uid.length === 0) {
    throw new Error("Sesi Firebase tidak valid.");
  }
  return uid;
}

function firestoreBase(): string {
  const projectId = requiredEnv("FIREBASE_PROJECT_ID");
  return `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents`;
}

async function firestoreGet(path: string, token: string) {
  const response = await fetch(`${firestoreBase()}/${path}`, {
    headers: { Authorization: `Bearer ${token}` },
  });
  if (response.status === 404) return null;
  if (!response.ok) throw new Error("Gagal membaca Firestore.");
  return response.json();
}

function textField(doc: any, key: string): string {
  return doc?.fields?.[key]?.stringValue ?? "";
}

async function ownedDocumentNames(
  collection: string,
  uid: string,
  token: string,
): Promise<string[]> {
  const response = await fetch(`${firestoreBase()}:runQuery`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${token}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      structuredQuery: {
        from: [{ collectionId: collection }],
        where: {
          fieldFilter: {
            field: { fieldPath: "userId" },
            op: "EQUAL",
            value: { stringValue: uid },
          },
        },
        limit: 400,
      },
    }),
  });
  if (!response.ok) throw new Error("Gagal membaca data pengguna.");
  const rows = await response.json();
  return rows
    .filter((row: any) => row.document?.name)
    .map((row: any) => row.document.name as string);
}

async function deleteOwnedDocuments(uid: string, token: string) {
  const collections = [
    "courseProgress",
    "testAttempts",
    "gameResults",
    "courseReviews",
  ];

  for (const collection of collections) {
    while (true) {
      const names = await ownedDocumentNames(collection, uid, token);
      if (names.length === 0) break;

      for (const name of names) {
        const response = await fetch(
          `https://firestore.googleapis.com/v1/${name}`,
          {
            method: "DELETE",
            headers: { Authorization: `Bearer ${token}` },
          },
        );
        if (!response.ok && response.status !== 404) {
          throw new Error("Gagal menghapus data pengguna.");
        }
      }

      if (names.length < 400) break;
    }
  }
}

async function deleteAuthUser(uid: string, token: string) {
  const projectId = requiredEnv("FIREBASE_PROJECT_ID");
  const response = await fetch(
    `https://identitytoolkit.googleapis.com/v1/projects/${projectId}/accounts:delete`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ localId: uid }),
    },
  );

  if (response.ok) return;
  const data = await response.json();
  if (data?.error?.message === "USER_NOT_FOUND") return;
  throw new Error("Gagal menghapus akun Firebase Auth.");
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return json({ error: "Metode tidak didukung." }, 405);
  }

  try {
    const authHeader = request.headers.get("Authorization") ?? "";
    const idToken = authHeader.startsWith("Bearer ")
      ? authHeader.slice(7)
      : "";
    if (!idToken) return json({ error: "Login diperlukan." }, 401);

    const body = await request.json();
    const targetUid = typeof body?.uid === "string" ? body.uid.trim() : "";
    if (!targetUid) return json({ error: "UID pengguna tidak valid." }, 400);

    const actorUid = await verifyFirebaseToken(idToken);
    if (actorUid === targetUid) {
      return json({ error: "Kamu tidak bisa menghapus akunmu sendiri." }, 400);
    }

    const token = await googleAccessToken();
    const actor = await firestoreGet(`users/${actorUid}`, token);
    const actorActive = actor?.fields?.isActive?.booleanValue;
    if (
      !actor ||
      textField(actor, "role") !== "superadmin" ||
      actorActive === false
    ) {
      return json(
        { error: "Hanya super admin aktif yang bisa menghapus pengguna." },
        403,
      );
    }

    const target = await firestoreGet(`users/${targetUid}`, token);
    if (target && textField(target, "role") === "superadmin") {
      return json(
        { error: "Akun super admin tidak bisa dihapus dari aplikasi." },
        400,
      );
    }

    const tombstone = {
      fields: {
        uid: { stringValue: targetUid },
        name: { stringValue: target ? textField(target, "name") : "" },
        email: { stringValue: target ? textField(target, "email") : "" },
        role: { stringValue: target ? textField(target, "role") : "" },
        deletedBy: { stringValue: actorUid },
        deletedAt: { timestampValue: new Date().toISOString() },
      },
    };
    const tombstoneResponse = await fetch(
      `${firestoreBase()}/deletedUsers/${encodeURIComponent(targetUid)}`,
      {
        method: "PATCH",
        headers: {
          Authorization: `Bearer ${token}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify(tombstone),
      },
    );
    if (!tombstoneResponse.ok) {
      throw new Error("Gagal menandai akun sebagai terhapus.");
    }

    await deleteOwnedDocuments(targetUid, token);

    if (target) {
      const deleteProfile = await fetch(
        `${firestoreBase()}/users/${encodeURIComponent(targetUid)}`,
        {
          method: "DELETE",
          headers: { Authorization: `Bearer ${token}` },
        },
      );
      if (!deleteProfile.ok && deleteProfile.status !== 404) {
        throw new Error("Gagal menghapus profil pengguna.");
      }
    }

    await deleteAuthUser(targetUid, token);
    return json({ ok: true, uid: targetUid });
  } catch (error) {
    console.error(error);
    return json(
      {
        error:
          error instanceof Error
            ? error.message
            : "Terjadi kesalahan saat menghapus pengguna.",
      },
      500,
    );
  }
});
