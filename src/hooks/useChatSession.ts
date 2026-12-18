import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import {
  onDisconnect,
  onValue,
  push,
  ref,
  serverTimestamp,
  set,
  update,
} from "firebase/database";
import { auth, db } from "../lib/firebase";
import type {
  ChatMessage,
  ChatSessionData,
  ReportReason,
} from "../types/chat";

interface MatchResponse {
  status: "searching" | "matched";
  sessionId?: string;
}

async function postApi<T>(path: string, body: Record<string, unknown>): Promise<T> {
  const user = auth?.currentUser;
  if (!user) throw new Error("Anonymous session not ready.");
  const token = await user.getIdToken();

  const response = await fetch(path, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${token}`,
    },
    body: JSON.stringify(body),
  });

  const data = (await response.json().catch(() => ({}))) as T & {
    error?: string;
  };
  if (!response.ok) {
    throw new Error(data.error || "Request failed. Please try again.");
  }
  return data;
}

export function useChatSession(
  uid: string | null,
  activeSessionId: string | null
) {
  const [session, setSession] = useState<ChatSessionData | null>(null);
  const [messages, setMessages] = useState<ChatMessage[]>([]);
  const [partnerTyping, setPartnerTyping] = useState(false);
  const [partnerReconnecting, setPartnerReconnecting] = useState(false);
  const [actionLoading, setActionLoading] = useState(false);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const [rateLimitWarning, setRateLimitWarning] = useState<string | null>(null);

  const recentSendTimesRef = useRef<number[]>([]);
  const typingTimeoutRef = useRef<number | null>(null);
  const isTypingRef = useRef(false);
  const partnerOnlineSeenRef = useRef(false);
  const disconnectTimerRef = useRef<number | null>(null);
  const initialJoinTimerRef = useRef<number | null>(null);

  const partnerUid = useMemo(() => {
    if (!session?.participants || !uid) return null;
    return Object.keys(session.participants).find((k) => k !== uid) ?? null;
  }, [session, uid]);

  useEffect(() => {
    partnerOnlineSeenRef.current = false;
    setPartnerReconnecting(false);

    const clearTimers = () => {
      if (disconnectTimerRef.current) {
        window.clearTimeout(disconnectTimerRef.current);
        disconnectTimerRef.current = null;
      }
      if (initialJoinTimerRef.current) {
        window.clearTimeout(initialJoinTimerRef.current);
        initialJoinTimerRef.current = null;
      }
    };

    if (!db || !activeSessionId || !uid) {
      clearTimers();
      setSession(null);
      setMessages([]);
      setPartnerTyping(false);
      return;
    }

    const connectedRef = ref(db, ".info/connected");
    const mySessionOnlineRef = ref(
      db,
      `sessions/${activeSessionId}/online/${uid}`
    );

    const syncOnlineState = () => {
      const isVisible =
        typeof document === "undefined" ||
        document.visibilityState === "visible";
      onDisconnect(mySessionOnlineRef).remove();
      set(mySessionOnlineRef, isVisible).catch(() => {});
    };

    const unsubConnected = onValue(connectedRef, (snap) => {
      if (snap.val() === true) {
        syncOnlineState();
      }
    });

    const handleVisibilityChange = () => {
      const isVisible = document.visibilityState === "visible";
      if (isVisible) {
        onDisconnect(mySessionOnlineRef).remove();
      }
      set(mySessionOnlineRef, isVisible).catch(() => {});
    };

    const handlePageHide = () => {
      set(mySessionOnlineRef, false).catch(() => {});
    };

    document.addEventListener("visibilitychange", handleVisibilityChange);
    window.addEventListener("pagehide", handlePageHide);

    initialJoinTimerRef.current = window.setTimeout(() => {
      if (!partnerOnlineSeenRef.current) {
        postApi("/api/end-session", {
          sessionId: activeSessionId,
          reason: "partner_disconnected",
        }).catch(() => {});
      }
    }, 35000);

    const sessionRef = ref(db, `sessions/${activeSessionId}`);
    const unsubSession = onValue(
      sessionRef,
      (snap) => {
        const val = snap.val() as
          | (ChatSessionData & {
              online?: Record<string, boolean>;
              messages?: Record<string, Omit<ChatMessage, "id">>;
            })
          | null;

        if (!val) {
          clearTimers();
          setSession((prev) =>
            prev ? { ...prev, status: "ended", endReason: "ended" } : null
          );
          setPartnerTyping(false);
          setPartnerReconnecting(false);
          return;
        }

        setSession({
          status: val.status,
          createdAt: val.createdAt,
          endedAt: val.endedAt,
          endedBy: val.endedBy,
          endReason: val.endReason,
          participants: val.participants ?? {},
          typing: val.typing ?? {},
        });

        if (val.status === "active" && val.messages) {
          const parsed: ChatMessage[] = Object.entries(val.messages)
            .map(([id, msg]) => ({
              id,
              senderId: msg.senderId,
              text: msg.text,
              createdAt:
                typeof msg.createdAt === "number" ? msg.createdAt : Date.now(),
              reactions: msg.reactions ?? {},
            }))
            .sort((a, b) => a.createdAt - b.createdAt);
          setMessages(parsed);
        }

        const otherUid = Object.keys(val.participants ?? {}).find(
          (k) => k !== uid
        );

        if (val.status === "active" && otherUid) {
          if (val.online?.[otherUid] === true) {
            partnerOnlineSeenRef.current = true;
            setPartnerReconnecting(false);
            if (initialJoinTimerRef.current) {
              window.clearTimeout(initialJoinTimerRef.current);
              initialJoinTimerRef.current = null;
            }
            if (disconnectTimerRef.current) {
              window.clearTimeout(disconnectTimerRef.current);
              disconnectTimerRef.current = null;
            }
          } else if (partnerOnlineSeenRef.current) {
            setPartnerReconnecting(true);
            if (!disconnectTimerRef.current) {
              disconnectTimerRef.current = window.setTimeout(() => {
                disconnectTimerRef.current = null;
                partnerOnlineSeenRef.current = false;
                setPartnerReconnecting(false);
                postApi("/api/end-session", {
                  sessionId: activeSessionId,
                  reason: "partner_disconnected",
                }).catch(() => {});
              }, 60000);
            }
          }
          setPartnerTyping(Boolean(val.typing?.[otherUid]));
        } else {
          clearTimers();
          setPartnerTyping(false);
          setPartnerReconnecting(false);
        }
      },
      (err) => {
        console.error("Session listener error:", err);
        setErrorMsg("Connection interrupted. Please try starting a new chat.");
      }
    );

    return () => {
      clearTimers();
      document.removeEventListener("visibilitychange", handleVisibilityChange);
      window.removeEventListener("pagehide", handlePageHide);
      unsubConnected();
      unsubSession();
    };
  }, [activeSessionId, uid]);

  const clearLocalSession = useCallback(() => {
    setSession(null);
    setMessages([]);
    setPartnerTyping(false);
    setPartnerReconnecting(false);
    setErrorMsg(null);
    setRateLimitWarning(null);
  }, []);

  const startMatching = useCallback(
    async (excludeUid?: string | null): Promise<MatchResponse> => {
      setErrorMsg(null);
      setActionLoading(true);
      try {
        return await postApi<MatchResponse>("/api/match", {
          excludeUid: excludeUid ?? null,
        });
      } catch (err: unknown) {
        const msg =
          err instanceof Error ? err.message : "Could not join matching queue.";
        setErrorMsg(msg);
        throw err;
      } finally {
        setActionLoading(false);
      }
    },
    []
  );

  const cancelSearching = useCallback(async () => {
    setActionLoading(true);
    try {
      await postApi("/api/cancel", {});
    } catch (err) {
      console.error("Cancel search error:", err);
    } finally {
      setActionLoading(false);
    }
  }, []);

  const endActiveSession = useCallback(
    async (reason: "left" | "next" = "left") => {
      if (!activeSessionId) return;
      setActionLoading(true);
      try {
        await postApi("/api/end-session", {
          sessionId: activeSessionId,
          reason,
        });
      } catch (err) {
        console.error("End session error:", err);
      } finally {
        setActionLoading(false);
      }
    },
    [activeSessionId]
  );

  const blockCurrentPartner = useCallback(async () => {
    if (!activeSessionId || !partnerUid) return;
    setActionLoading(true);
    try {
      await postApi("/api/block", {
        sessionId: activeSessionId,
        targetUid: partnerUid,
      });
    } catch (err) {
      console.error("Block partner error:", err);
      setErrorMsg("Failed to block user. Please try again.");
    } finally {
      setActionLoading(false);
    }
  }, [activeSessionId, partnerUid]);

  const reportCurrentPartner = useCallback(
    async (
      reason: ReportReason,
      details: string,
      alsoBlock: boolean
    ): Promise<boolean> => {
      if (!activeSessionId || !partnerUid) return false;
      setActionLoading(true);
      try {
        await postApi("/api/report", {
          sessionId: activeSessionId,
          targetUid: partnerUid,
          reason,
          details: details.trim().slice(0, 300),
          alsoBlock,
        });
        return true;
      } catch (err: unknown) {
        const msg =
          err instanceof Error ? err.message : "Could not submit report.";
        setErrorMsg(msg);
        return false;
      } finally {
        setActionLoading(false);
      }
    },
    [activeSessionId, partnerUid]
  );

  const setTypingStatus = useCallback(
    (typing: boolean) => {
      if (!db || !activeSessionId || !uid || session?.status !== "active") {
        return;
      }
      if (isTypingRef.current === typing) return;
      isTypingRef.current = typing;
      set(
        ref(db, `sessions/${activeSessionId}/typing/${uid}`),
        typing
      ).catch(() => {});
    },
    [activeSessionId, uid, session?.status]
  );

  const handleInputTyping = useCallback(() => {
    setTypingStatus(true);
    if (typingTimeoutRef.current) {
      window.clearTimeout(typingTimeoutRef.current);
    }
    typingTimeoutRef.current = window.setTimeout(() => {
      setTypingStatus(false);
    }, 1800);
  }, [setTypingStatus]);

  const toggleReaction = useCallback(
    async (messageId: string, emoji: string) => {
      if (!db || !activeSessionId || !uid || session?.status !== "active") {
        return;
      }
      const target = messages.find((m) => m.id === messageId);
      const currentEmoji = target?.reactions?.[uid];
      const nextVal = currentEmoji === emoji ? null : emoji;
      try {
        await set(
          ref(
            db,
            `sessions/${activeSessionId}/messages/${messageId}/reactions/${uid}`
          ),
          nextVal
        );
      } catch (err) {
        console.error("Reaction failed:", err);
      }
    },
    [activeSessionId, uid, session?.status, messages]
  );

  const sendMessage = useCallback(
    async (rawText: string): Promise<boolean> => {
      if (!db || !activeSessionId || !uid) return false;
      if (session?.status !== "active") return false;

      const text = rawText.trim();
      if (!text) return false;
      if (text.length > 1000) {
        setRateLimitWarning("Message cannot exceed 1000 characters.");
        return false;
      }

      const now = Date.now();
      const recent = recentSendTimesRef.current.filter((t) => now - t < 5000);
      if (
        recent.length >= 6 ||
        (recent.length > 0 && now - recent[recent.length - 1] < 400)
      ) {
        setRateLimitWarning(
          "You are sending messages too quickly. Please slow down."
        );
        window.setTimeout(() => setRateLimitWarning(null), 2500);
        return false;
      }

      recent.push(now);
      recentSendTimesRef.current = recent;
      setRateLimitWarning(null);

      if (typingTimeoutRef.current) {
        window.clearTimeout(typingTimeoutRef.current);
      }
      isTypingRef.current = false;

      const newMsgRef = push(ref(db, `sessions/${activeSessionId}/messages`));
      if (!newMsgRef.key) return false;

      try {
        await update(ref(db), {
          [`sessions/${activeSessionId}/messages/${newMsgRef.key}`]: {
            senderId: uid,
            text,
            createdAt: serverTimestamp(),
          },
          [`sessions/${activeSessionId}/lastMsgAt/${uid}`]: serverTimestamp(),
          [`sessions/${activeSessionId}/typing/${uid}`]: false,
        });
        return true;
      } catch (err) {
        console.error("Send message failed:", err);
        setRateLimitWarning("Message could not be sent. Please wait a moment.");
        window.setTimeout(() => setRateLimitWarning(null), 2500);
        return false;
      }
    },
    [activeSessionId, uid, session?.status]
  );

  return {
    session,
    messages,
    partnerUid,
    partnerTyping,
    partnerReconnecting,
    actionLoading,
    errorMsg,
    rateLimitWarning,
    setErrorMsg,
    clearLocalSession,
    startMatching,
    cancelSearching,
    endActiveSession,
    blockCurrentPartner,
    reportCurrentPartner,
    handleInputTyping,
    toggleReaction,
    sendMessage,
  };
}
