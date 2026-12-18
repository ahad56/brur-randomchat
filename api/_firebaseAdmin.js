const { cert, getApps, initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { getDatabase } = require("firebase-admin/database");

function parseServiceAccount(raw) {
  let cleaned = raw
    .trim()
    .replace(/[\u201C\u201D]/g, '"')
    .replace(/\u00A0/g, " ");

  if (!cleaned.startsWith("{")) {
    cleaned = "{" + cleaned;
  }
  cleaned = cleaned.replace(/,\s*$/, "");
  if (!cleaned.endsWith("}")) {
    cleaned = cleaned + "}";
  }

  let obj;
  try {
    obj = JSON.parse(cleaned);
  } catch (e) {
    throw new Error("Invalid FIREBASE_SERVICE_ACCOUNT_JSON: " + e.message);
  }

  if (obj && typeof obj.private_key === "string") {
    obj.private_key = obj.private_key.replace(/\\n/g, "\n");
  }
  return obj;
}

function getAdminApp() {
  if (getApps().length > 0) {
    return getApps()[0];
  }

  const rawJson = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
  const databaseURL =
    process.env.FIREBASE_DATABASE_URL || process.env.VITE_FIREBASE_DATABASE_URL;

  if (!rawJson) {
    throw new Error("Missing FIREBASE_SERVICE_ACCOUNT_JSON in Vercel.");
  }
  if (!databaseURL) {
    throw new Error("Missing VITE_FIREBASE_DATABASE_URL in Vercel.");
  }

  const serviceAccount = parseServiceAccount(rawJson);
  return initializeApp({
    credential: cert(serviceAccount),
    databaseURL,
  });
}

function getAdminServices() {
  const app = getAdminApp();
  return {
    adminAuth: getAuth(app),
    adminDb: getDatabase(app),
  };
}

async function verifyUidFromRequest(req) {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    req._authError = "Missing Authorization Bearer token.";
    return null;
  }
  const idToken = authHeader.slice(7).trim();
  if (!idToken) {
    req._authError = "Empty ID token.";
    return null;
  }

  try {
    const { adminAuth } = getAdminServices();
    const decoded = await adminAuth.verifyIdToken(idToken);
    return decoded.uid;
  } catch (err) {
    req._authError =
      "Auth check failed: " + (err && err.message ? err.message : String(err));
    return null;
  }
}

function parseBody(req) {
  if (!req.body) return {};
  if (typeof req.body === "string") {
    try {
      return JSON.parse(req.body);
    } catch {
      return {};
    }
  }
  return req.body;
}

module.exports = { getAdminServices, verifyUidFromRequest, parseBody };
