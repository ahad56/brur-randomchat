const {
  getAdminServices,
  verifyUidFromRequest,
  parseBody,
} = require("./_firebaseAdmin");

module.exports = async function handler(req, res) {
  if (req.method !== "POST") {
    return res.status(405).json({ error: "Method not allowed" });
  }

  const uid = await verifyUidFromRequest(req);
  if (!uid) {
    return res.status(401).json({ error: "Authentication required." });
  }

  const body = parseBody(req);
  const { sessionId, targetUid, reason, details, alsoBlock } = body;
  if (
    typeof sessionId !== "string" ||
    typeof targetUid !== "string" ||
    targetUid === uid ||
    !["spam", "harassment", "inappropriate", "other"].includes(reason)
  ) {
    return res.status(400).json({ error: "Invalid report parameters." });
  }

  const { adminDb } = getAdminServices();
  const session = (await adminDb.ref(`sessions/${sessionId}`).get()).val();

  if (
    !session ||
    !session.participants ||
    !session.participants[uid] ||
    !session.participants[targetUid]
  ) {
    return res.status(403).json({ error: "Invalid session participants." });
  }

  const now = Date.now();
  const reporterRl = (await adminDb.ref(`rateLimits/${uid}`).get()).val() || {};

  if (reporterRl.lastReportAt && now - reporterRl.lastReportAt < 10000) {
    return res
      .status(429)
      .json({ error: "Please wait before submitting another report." });
  }

  const targetRl =
    (await adminDb.ref(`rateLimits/${targetUid}`).get()).val() || {};
  const newReportCount = (targetRl.reportCount || 0) + 1;
  const reportId = adminDb.ref("reports").push().key;

  const updates = {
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
    updates[`rateLimits/${targetUid}/restrictedUntil`] = now + 3600000;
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
};
