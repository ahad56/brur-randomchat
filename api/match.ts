import type { VercelRequest, VercelResponse } from "@vercel/node";
import { getAdminServices, verifyUidFromRequest } from "./_firebaseAdmin";

interface QueueEntry {
  uid: string;
  queuedAt: number;
  heartbeatAt: number;
  excludeUid?: string | null;
}

interface RateLimitDoc {
  lastMatchAt?: number;
  windowStart?: number;
  matchCountWindow?: number;
  restrictedUntil?: number;
}

export default async function handler(req: VercelRequest, res: VercelResponse) {
  if (req.method !== "POST") {
    return res.status(405).json({ error: "Method not allowed" });
  }

  const uid = await verifyUidFromRequest(req);
  if (!uid) {
    return res.status(401).json({ error: "Anonymous session required." });
  }

  try {
    const { adminDb } = getAdminServices();
    const now = Date.now();
    const excludeUid =
      typeof req.body?.excludeUid === "string" ? req.body.excludeUid : null;

    const rlRef = adminDb.ref(`rateLimits/${uid}`);
    const rl = ((await rlRef.get()).val() as RateLimitDoc | null) ?? {};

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

    const inSameWindow = rl.windowStart && now - rl.windowStart < 60_000;
    const nextCount = inSameWindow ? (rl.matchCountWindow ?? 0) + 1 : 1;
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

    const currentState = (
      await adminDb.ref(`userStates/${uid}`).get()
    ).val() as { status?: string; sessionId?: string | null } | null;

    if (currentState?.status === "matched" && currentState.sessionId) {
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

    const myBlocks = new Set(Object.keys(myBlocksSnap.val() ?? {}));
    const blockedMe = new Set(Object.keys(blockedMeSnap.val() ?? {}));
    const onlineUsers = new Set(Object.keys(presenceSnap.val() ?? {}));

    let matchedCandidate: string | null = null;

    const txResult = await adminDb
      .ref("matchQueue")
      .transaction((queue: Record<string, QueueEntry> | null) => {
        matchedCandidate = null;
        const currentQueue: Record<string, QueueEntry> = queue
          ? { ...queue }
          : {};

        delete currentQueue[uid];
        for (const [candidateUid, entry] of Object.entries(currentQueue)) {
          if (
            !entry ||
            !onlineUsers.has(candidateUid) ||
            now - (entry.heartbeatAt || entry.queuedAt || 0) > 120_000
          ) {
            delete currentQueue[candidateUid];
          }
        }

        const eligibleAll = Object.values(currentQueue).filter((entry) => {
          if (entry.uid === uid) return false;
          if (myBlocks.has(entry.uid) || blockedMe.has(entry.uid)) return false;
          if (entry.excludeUid === uid && now - entry.queuedAt < 15_000) {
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
                  !excludeUid || e.uid !== excludeUid || now - e.queuedAt > 15_000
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
        const cleanup: Record<string, null> = {};
        oldSessionsSnap.forEach((child) => {
          const val = child.val() as { endedAt?: number; createdAt?: number };
          if (now - (val.endedAt || val.createdAt || 0) > 300_000 && child.key) {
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
    return res.status(500).json({ error: "Matching service error." });
  }
}
