const { getAdminServices } = require("./_firebaseAdmin");

module.exports = async function handler(req, res) {
  const rawJson = process.env.FIREBASE_SERVICE_ACCOUNT_JSON || "";
  const dbUrl =
    process.env.FIREBASE_DATABASE_URL ||
    process.env.VITE_FIREBASE_DATABASE_URL ||
    "";

  const info = {
    hasServiceAccount: Boolean(rawJson),
    serviceAccountLength: rawJson.length,
    startsWithBrace: rawJson.trim().startsWith("{"),
    endsWithBrace: rawJson.trim().endsWith("}"),
    hasDatabaseUrl: Boolean(dbUrl),
    parsedProjectId: null,
    jsonParseError: null,
    adminInitOk: false,
    error: null,
  };

  try {
    const parsed = JSON.parse(rawJson.trim().replace(/[\u201C\u201D]/g, '"'));
    info.parsedProjectId = parsed.project_id || null;
  } catch (e) {
    info.jsonParseError = e.message;
  }

  try {
    getAdminServices();
    info.adminInitOk = true;
  } catch (err) {
    info.error = err && err.message ? err.message : String(err);
  }

  return res.status(200).json(info);
};
