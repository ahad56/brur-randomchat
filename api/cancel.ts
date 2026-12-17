import type { VercelRequest, VercelResponse } from "@vercel/node";
import { getAdminServices, verifyUidFromRequest } from "./_firebaseAdmin";

export default async function handler(req: VercelRequest, res: VercelResponse) {
  if (req.method !== "POST") {
    return res.status(405).json({ error: "Method not allowed" });
  }

  const uid = await verifyUidFromRequest(req);
  if (!uid) {
    return res.status(401).json({ error: "Authentication required." });
  }

  const { adminDb } = getAdminServices();
  await adminDb.ref().update({
    [`matchQueue/${uid}`]: null,
    [`userStates/${uid}`]: {
      status: "idle",
      sessionId: null,
      updatedAt: Date.now(),
    },
  });

  return res.status(200).json({ ok: true });
}
