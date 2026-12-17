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

  const sessionId = req.body?.sessionId;
  const rawReason = req.body?.reason;
  const reason =
    rawReason === "next" || rawReason === "partner_disconnected"
      ? rawReason
      : "left";

  if (typeof sessionId !== "string" || !sessionId) {
    return res.status(400).json({ error: "Valid sessionId required." });
  }

  const { adminDb } = getAdminServices();
  const sessionSnap = await adminDb.ref(`sessions/${sessionId}`).get();
  const session = sessionSnap.val() as {
    status?: string;
    participants?: Record<string, boolean>;
  } | null;

  if (!session || !session.participants?.[uid]) {
    return res.status(403).json({ error: "Not a session participant." });
  }

  const now = Date.now();
  const partnerUid = Object.keys(session.participants).find((k) => k !== uid);

  const updates: Record<string, unknown> = {
    [`userStates/${uid}`]: {
      status: "idle",
      sessionId: null,
      updatedAt: now,
    },
  };

  if (session.status === "active") {
    updates[`sessions/${sessionId}/status`] = "ended";
    updates[`sessions/${sessionId}/endedAt`] = now;
    updates[`sessions/${sessionId}/endedBy`] =
      reason === "partner_disconnected" && partnerUid ? partnerUid : uid;
    updates[`sessions/${sessionId}/endReason`] = reason;
    updates[`sessions/${sessionId}/messages`] = null;
    updates[`sessions/${sessionId}/typing`] = null;
    updates[`sessions/${sessionId}/lastMsgAt`] = null;
    updates[`sessions/${sessionId}/online`] = null;

    if (partnerUid) {
      updates[`userStates/${partnerUid}`] = {
        status: "idle",
        sessionId: null,
        updatedAt: now,
      };
    }
  }

  await adminDb.ref().update(updates);
  return res.status(200).json({ ok: true });
}
