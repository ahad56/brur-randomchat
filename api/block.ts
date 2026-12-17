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

  const { sessionId, targetUid } = req.body ?? {};
  if (
    typeof sessionId !== "string" ||
    typeof targetUid !== "string" ||
    targetUid === uid
  ) {
    return res.status(400).json({ error: "Invalid block request." });
  }

  const { adminDb } = getAdminServices();
  const session = (await adminDb.ref(`sessions/${sessionId}`).get()).val() as {
    status?: string;
    participants?: Record<string, boolean>;
  } | null;

  if (
    !session ||
    !session.participants?.[uid] ||
    !session.participants?.[targetUid]
  ) {
    return res.status(403).json({ error: "Invalid session participants." });
  }

  const now = Date.now();
  const updates: Record<string, unknown> = {
    [`blocks/${uid}/${targetUid}`]: true,
    [`blockedBy/${targetUid}/${uid}`]: true,
    [`userStates/${uid}`]: { status: "idle", sessionId: null, updatedAt: now },
    [`userStates/${targetUid}`]: {
      status: "idle",
      sessionId: null,
      updatedAt: now,
    },
  };

  if (session.status === "active") {
    updates[`sessions/${sessionId}/status`] = "ended";
    updates[`sessions/${sessionId}/endedAt`] = now;
    updates[`sessions/${sessionId}/endedBy`] = uid;
    updates[`sessions/${sessionId}/endReason`] = "ended";
    updates[`sessions/${sessionId}/messages`] = null;
    updates[`sessions/${sessionId}/typing`] = null;
    updates[`sessions/${sessionId}/lastMsgAt`] = null;
    updates[`sessions/${sessionId}/online`] = null;
  }

  await adminDb.ref().update(updates);
  return res.status(200).json({ ok: true });
}
