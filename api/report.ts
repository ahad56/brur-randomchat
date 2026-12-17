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

  const { sessionId, targetUid, reason, details, alsoBlock } = req.body ?? {};
  if (
    typeof sessionId !== "string" ||
    typeof targetUid !== "string" ||
    targetUid === uid ||
    !["spam", "harassment", "inappropriate", "other"].includes(reason)
  ) {
    return res.status(400).json({ error: "Invalid report parameters." });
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
  const reporterRl = ((await adminDb.ref(`rateLimits/${uid}`).get()).val() as {
    lastReportAt?: number;
  } | null) ?? {};

  if (reporterRl.lastReportAt && now - reporterRl.lastReportAt < 10_000) {
    return res
      .status(429)
      .json({ error: "Please wait before submitting another report." });
  }

  const targetRl = ((
    await adminDb.ref(`rateLimits/${targetUid}`).get()
  ).val() as { reportCount?: number } | null) ?? {};

  const newReportCount = (targetRl.reportCount ?? 0) + 1;
  const reportId = adminDb.ref("reports").push().key;

  const updates: Record<string, unknown> = {
    [`reports/${reportId}`]: {
      reporterUid: uid,
      reportedUid: targetUid,
      sessionId,
      reason,
      details: typeof details === "string" ? details.trim().slice(0, 300) : "",
      createdAt: now,
    },
    [`rateLimits/${uid}/lastReportAt`]: now,
    [`rateLimits/${targetUid}/reportCount`]: newReportCount,
  };

  if (newReportCount >= 4) {
    updates[`rateLimits/${targetUid}/restrictedUntil`] = now + 3_600_000;
  }

  if (Boolean(alsoBlock)) {
    updates[`blocks/${uid}/${targetUid}`] = true;
    updates[`blockedBy/${targetUid}/${uid}`] = true;
    updates[`userStates/${uid}`] = {
      status: "idle",
      sessionId: null,
      updatedAt: now,
    };
    updates[`userStates/${targetUid}`] = {
      status: "idle",
      sessionId: null,
      updatedAt: now,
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
  }

  await adminDb.ref().update(updates);
  return res.status(200).json({ ok: true });
}
