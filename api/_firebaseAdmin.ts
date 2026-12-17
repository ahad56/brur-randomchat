import { cert, getApps, initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { getDatabase } from "firebase-admin/database";
import type { VercelRequest } from "@vercel/node";

function getAdminApp() {
  if (getApps().length > 0) {
    return getApps()[0];
  }

  const rawJson = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
  const databaseURL =
    process.env.FIREBASE_DATABASE_URL || process.env.VITE_FIREBASE_DATABASE_URL;

  if (!rawJson || !databaseURL) {
    throw new Error(
      "Missing FIREBASE_SERVICE_ACCOUNT_JSON or VITE_FIREBASE_DATABASE_URL."
    );
  }

  const serviceAccount = JSON.parse(rawJson);
  return initializeApp({
    credential: cert(serviceAccount),
    databaseURL,
  });
}

export function getAdminServices() {
  const app = getAdminApp();
  return {
    adminAuth: getAuth(app),
    adminDb: getDatabase(app),
  };
}

export async function verifyUidFromRequest(
  req: VercelRequest
): Promise<string | null> {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    return null;
  }
  const idToken = authHeader.slice(7).trim();
  if (!idToken) return null;

  try {
    const { adminAuth } = getAdminServices();
    const decoded = await adminAuth.verifyIdToken(idToken);
    return decoded.uid;
  } catch {
    return null;
  }
}
