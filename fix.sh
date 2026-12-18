#!/usr/bin/env bash
set -e

rm -rf api/api api/*.ts

cat << '__EOF__' > api/package.json
{
  "type": "commonjs"
}
__EOF__

cat << '__EOF__' > api/_firebaseAdmin.js
const { cert, getApps, initializeApp } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { getDatabase } = require("firebase-admin/database");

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
__EOF__

cat << '__EOF__' > api/match.js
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
    return res.status(401).json({ error: "Anonymous session required." });
  }

  try {
    const { adminDb } = getAdminServices();
    const body = parseBody(req);
    const now = Date.now();
    const excludeUid =
      typeof body.excludeUid === "string" ? body.excludeUid : null;

    const rlRef = adminDb.ref(`rateLimits/${uid}`);
    const rl = (await rlRef.get()).val() || {};

    if (rl.restrictedUntil && rl.restrictedUntil > now) {
      return res.status(403).json({
        error:
          "Your session is temporarily restricted due to community safety reports.",
      });
    }

    if (rl.lastMatchAt && now - rl.lastMatchAt < 900) {
      return res
        .status(429)
        .json({ error: "Please wait a second before searching again." });
    }

    const inSameWindow = rl.windowStart && now - rl.windowStart < 60000;
    const nextCount = inSameWindow ? (rl.matchCountWindow || 0) + 1 : 1;
    if (nextCount > 20) {
      return res
        .status(429)
        .json({ error: "Too many match requests. Please pause for a minute." });
    }

    await rlRef.update({
      lastMatchAt: now,
      windowStart: inSameWindow ? rl.windowStart : now,
      matchCountWindow: nextCount,
    });

    const currentState = (await adminDb.ref(`userStates/${uid}`).get()).val();
    if (currentState && currentState.status === "matched" && currentState.sessionId) {
      const activeStatus = (
        await adminDb.ref(`sessions/${currentState.sessionId}/status`).get()
      ).val();
      if (activeStatus === "active") {
        return res
          .status(200)
          .json({ status: "matched", sessionId: currentState.sessionId });
      }
    }

    const [myBlocksSnap, blockedMeSnap, presenceSnap] = await Promise.all([
      adminDb.ref(`blocks/${uid}`).get(),
      adminDb.ref(`blockedBy/${uid}`).get(),
      adminDb.ref("presence").get(),
    ]);

    const myBlocks = new Set(Object.keys(myBlocksSnap.val() || {}));
    const blockedMe = new Set(Object.keys(blockedMeSnap.val() || {}));
    const onlineUsers = new Set(Object.keys(presenceSnap.val() || {}));

    let matchedCandidate = null;

    const txResult = await adminDb.ref("matchQueue").transaction((queue) => {
      matchedCandidate = null;
      const currentQueue = queue ? { ...queue } : {};

      delete currentQueue[uid];
      for (const [candidateUid, entry] of Object.entries(currentQueue)) {
        if (
          !entry ||
          !onlineUsers.has(candidateUid) ||
          now - (entry.heartbeatAt || entry.queuedAt || 0) > 120000
        ) {
          delete currentQueue[candidateUid];
        }
      }

      const eligibleAll = Object.values(currentQueue).filter((entry) => {
        if (entry.uid === uid) return false;
        if (myBlocks.has(entry.uid) || blockedMe.has(entry.uid)) return false;
        if (entry.excludeUid === uid && now - entry.queuedAt < 15000) {
          return false;
        }
        return true;
      });

      const preferred = excludeUid
        ? eligibleAll.filter((e) => e.uid !== excludeUid)
        : eligibleAll;

      const pool =
        preferred.length > 0
          ? preferred
          : eligibleAll.filter(
              (e) =>
                !excludeUid || e.uid !== excludeUid || now - e.queuedAt > 15000
            );

      if (pool.length > 0) {
        const picked = pool[Math.floor(Math.random() * pool.length)];
        matchedCandidate = picked.uid;
        delete currentQueue[picked.uid];
        return currentQueue;
      }

      currentQueue[uid] = {
        uid,
        queuedAt: now,
        heartbeatAt: now,
        excludeUid,
      };
      return currentQueue;
    });

    if (!txResult.committed) {
      return res
        .status(409)
        .json({ error: "Could not complete matching. Please retry." });
    }

    if (matchedCandidate) {
      const sessionId = adminDb.ref("sessions").push().key;
      if (!sessionId) {
        return res
          .status(500)
          .json({ error: "Could not allocate chat session." });
      }

      await adminDb.ref().update({
        [`sessions/${sessionId}`]: {
          status: "active",
          createdAt: now,
          participants: { [uid]: true, [matchedCandidate]: true },
          typing: { [uid]: false, [matchedCandidate]: false },
        },
        [`userStates/${uid}`]: {
          status: "matched",
          sessionId,
          updatedAt: now,
        },
        [`userStates/${matchedCandidate}`]: {
          status: "matched",
          sessionId,
          updatedAt: now,
        },
      });

      const oldSessionsSnap = await adminDb
        .ref("sessions")
        .orderByChild("status")
        .equalTo("ended")
        .limitToFirst(10)
        .get();
      if (oldSessionsSnap.exists()) {
        const cleanup = {};
        oldSessionsSnap.forEach((child) => {
          const val = child.val() || {};
          if (now - (val.endedAt || val.createdAt || 0) > 300000 && child.key) {
            cleanup[`sessions/${child.key}`] = null;
          }
        });
        if (Object.keys(cleanup).length > 0) {
          await adminDb.ref().update(cleanup);
        }
      }

      return res.status(200).json({ status: "matched", sessionId });
    }

    await adminDb.ref(`userStates/${uid}`).set({
      status: "searching",
      sessionId: null,
      updatedAt: now,
    });

    return res.status(200).json({ status: "searching" });
  } catch (err) {
    console.error("Match error:", err);
    return res.status(500).json({ error: err.message || "Matching service error." });
  }
};
__EOF__

cat << '__EOF__' > api/cancel.js
const { getAdminServices, verifyUidFromRequest } = require("./_firebaseAdmin");

module.exports = async function handler(req, res) {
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
};
__EOF__

cat << '__EOF__' > api/end-session.js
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
  const sessionId = body.sessionId;
  const rawReason = body.reason;
  const reason =
    rawReason === "next" || rawReason === "partner_disconnected"
      ? rawReason
      : "left";

  if (typeof sessionId !== "string" || !sessionId) {
    return res.status(400).json({ error: "Valid sessionId required." });
  }

  const { adminDb } = getAdminServices();
  const session = (await adminDb.ref(`sessions/${sessionId}`).get()).val();

  if (!session || !session.participants || !session.participants[uid]) {
    return res.status(403).json({ error: "Not a session participant." });
  }

  const now = Date.now();
  const partnerUid = Object.keys(session.participants).find((k) => k !== uid);

  const updates = {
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
};
__EOF__

cat << '__EOF__' > api/block.js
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
  const { sessionId, targetUid } = body;
  if (
    typeof sessionId !== "string" ||
    typeof targetUid !== "string" ||
    targetUid === uid
  ) {
    return res.status(400).json({ error: "Invalid block request." });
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
  const updates = {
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
};
__EOF__

cat << '__EOF__' > api/report.js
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
__EOF__

echo "✅ API converted to pure CommonJS!"
