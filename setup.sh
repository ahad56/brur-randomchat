#!/usr/bin/env bash
set -e

mkdir -p api src/components src/hooks src/lib src/types

cat << '__BRUR_EOF__' > package.json
{
  "name": "brur-randomchat",
  "private": true,
  "version": "1.0.0",
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "tsc && vite build",
    "preview": "vite preview"
  },
  "dependencies": {
    "firebase": "^11.0.2",
    "firebase-admin": "^13.0.1",
    "lucide-react": "^0.460.0",
    "react": "^18.3.1",
    "react-dom": "^18.3.1"
  },
  "devDependencies": {
    "@types/react": "^18.3.12",
    "@types/react-dom": "^18.3.2",
    "@vercel/node": "^3.2.25",
    "@vitejs/plugin-react": "^4.3.3",
    "autoprefixer": "^10.4.20",
    "postcss": "^10.4.20",
    "tailwindcss": "^3.4.15",
    "typescript": "^5.6.3",
    "vite": "^5.4.11"
  }
}
__BRUR_EOF__

cat << '__BRUR_EOF__' > .gitignore
node_modules
dist
.env
.env.local
*.log
__BRUR_EOF__

cat << '__BRUR_EOF__' > .env.example
VITE_FIREBASE_API_KEY=
VITE_FIREBASE_AUTH_DOMAIN=
VITE_FIREBASE_DATABASE_URL=
VITE_FIREBASE_PROJECT_ID=
VITE_FIREBASE_STORAGE_BUCKET=
VITE_FIREBASE_MESSAGING_SENDER_ID=
VITE_FIREBASE_APP_ID=
FIREBASE_SERVICE_ACCOUNT_JSON=
__BRUR_EOF__

cat << '__BRUR_EOF__' > vercel.json
{
  "rewrites": [
    {
      "source": "/((?!api/).*)",
      "destination": "/index.html"
    }
  ]
}
__BRUR_EOF__

cat << '__BRUR_EOF__' > tsconfig.json
{
  "compilerOptions": {
    "target": "ES2020",
    "useDefineForClassFields": true,
    "lib": ["ES2020", "DOM", "DOM.Iterable"],
    "module": "ESNext",
    "skipLibCheck": true,
    "moduleResolution": "bundler",
    "allowImportingTsExtensions": true,
    "resolveJsonModule": true,
    "isolatedModules": true,
    "noEmit": true,
    "jsx": "react-jsx",
    "strict": true,
    "noUnusedLocals": true,
    "noUnusedParameters": true,
    "noFallthroughCasesInSwitch": true
  },
  "include": ["src"]
}
__BRUR_EOF__

cat << '__BRUR_EOF__' > vite.config.ts
import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";

export default defineConfig({
  plugins: [react()],
});
__BRUR_EOF__

cat << '__BRUR_EOF__' > tailwind.config.js
/** @type {import('tailwindcss').Config} */
export default {
  content: ["./index.html", "./src/**/*.{js,ts,jsx,tsx}"],
  theme: {
    extend: {
      fontFamily: {
        sans: [
          "Inter",
          "-apple-system",
          "BlinkMacSystemFont",
          "Segoe UI",
          "Roboto",
          "sans-serif",
        ],
      },
      colors: {
        navy: {
          950: "#080F1E",
          900: "#0D172B",
          850: "#121E36",
          800: "#182744",
          700: "#24375C",
        },
      },
    },
  },
  plugins: [],
};
__BRUR_EOF__

cat << '__BRUR_EOF__' > postcss.config.js
export default {
  plugins: {
    tailwindcss: {},
    autoprefixer: {},
  },
};
__BRUR_EOF__

cat << '__BRUR_EOF__' > index.html
<!doctype html>
<html lang="en" class="dark">
  <head>
    <meta charset="UTF-8" />
    <meta
      name="viewport"
      content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no, viewport-fit=cover"
    />
    <meta name="theme-color" content="#080F1E" />
    <meta
      name="description"
      content="BRUR RandomChat — Anonymous 1-on-1 text chat made for students of Begum Rokeya University, Rangpur. An independent student project."
    />
    <title>BRUR RandomChat — Meet Someone New</title>
    <link rel="preconnect" href="https://fonts.googleapis.com" />
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
    <link
      href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap"
      rel="stylesheet"
    />
  </head>
  <body class="bg-[#080F1E] text-white antialiased selection:bg-white selection:text-[#080F1E]">
    <div id="root"></div>
    <script type="module" src="/src/main.tsx"></script>
  </body>
</html>
__BRUR_EOF__

cat << '__BRUR_EOF__' > database.rules.json
{
  "rules": {
    ".read": false,
    ".write": false,

    "presence": {
      ".read": "auth != null",
      "$uid": {
        ".write": "auth != null && auth.uid === $uid",
        ".validate": "!newData.exists() || (newData.hasChildren(['online', 'joinedAt']) && newData.child('online').val() === true && newData.child('joinedAt').isNumber())"
      }
    },

    "matchQueue": {
      "$uid": {
        ".read": "auth != null && auth.uid === $uid",
        ".write": "auth != null && auth.uid === $uid && !newData.exists()"
      }
    },

    "userStates": {
      "$uid": {
        ".read": "auth != null && auth.uid === $uid",
        ".write": false
      }
    },

    "sessions": {
      "$sessionId": {
        ".read": "auth != null && data.child('participants').child(auth.uid).val() === true",
        ".write": false,

        "online": {
          "$uid": {
            ".write": "auth != null && auth.uid === $uid && root.child('sessions').child($sessionId).child('participants').child(auth.uid).val() === true",
            ".validate": "!newData.exists() || newData.isBoolean()"
          }
        },

        "typing": {
          "$uid": {
            ".write": "auth != null && auth.uid === $uid && root.child('sessions').child($sessionId).child('participants').child(auth.uid).val() === true && root.child('sessions').child($sessionId).child('status').val() === 'active'",
            ".validate": "newData.isBoolean()"
          }
        },

        "lastMsgAt": {
          "$uid": {
            ".write": "auth != null && auth.uid === $uid && root.child('sessions').child($sessionId).child('participants').child(auth.uid).val() === true && root.child('sessions').child($sessionId).child('status').val() === 'active'",
            ".validate": "newData.isNumber() && newData.val() === now && (!data.exists() || now - data.val() >= 350)"
          }
        },

        "messages": {
          ".read": "auth != null && root.child('sessions').child($sessionId).child('participants').child(auth.uid).val() === true",
          "$messageId": {
            ".write": "auth != null && !data.exists() && newData.exists() && root.child('sessions').child($sessionId).child('participants').child(auth.uid).val() === true && root.child('sessions').child($sessionId).child('status').val() === 'active' && newData.parent().parent().child('lastMsgAt').child(auth.uid).val() === now",
            ".validate": "newData.hasChildren(['senderId', 'text', 'createdAt']) && newData.child('senderId').val() === auth.uid && newData.child('text').isString() && newData.child('text').val().length >= 1 && newData.child('text').val().length <= 1000 && newData.child('createdAt').val() === now"
          }
        }
      }
    },

    "blocks": { ".read": false, ".write": false },
    "blockedBy": { ".read": false, ".write": false },
    "reports": { ".read": false, ".write": false },
    "rateLimits": { ".read": false, ".write": false }
  }
}
__BRUR_EOF__

cat << '__BRUR_EOF__' > src/vite-env.d.ts
/// <reference types="vite/client" />
__BRUR_EOF__

cat << '__BRUR_EOF__' > src/index.css
@tailwind base;
@tailwind components;
@tailwind utilities;

@layer base {
  html,
  body {
    height: 100%;
    background-color: #080f1e;
    color: #ffffff;
    -webkit-tap-highlight-color: transparent;
  }
}

@keyframes fadeIn {
  from { opacity: 0; transform: translateY(6px); }
  to { opacity: 1; transform: translateY(0); }
}

@keyframes msgIn {
  from { opacity: 0; transform: translateY(8px) scale(0.98); }
  to { opacity: 1; transform: translateY(0) scale(1); }
}

@keyframes typingBounce {
  0%, 80%, 100% { transform: translateY(0); opacity: 0.45; }
  40% { transform: translateY(-4px); opacity: 1; }
}

.animate-fade-in { animation: fadeIn 0.24s ease-out forwards; }
.animate-msg-in { animation: msgIn 0.18s ease-out forwards; }
.typing-dot-1 { animation: typingBounce 1.2s infinite ease-in-out; }
.typing-dot-2 { animation: typingBounce 1.2s infinite ease-in-out 0.18s; }
.typing-dot-3 { animation: typingBounce 1.2s infinite ease-in-out 0.36s; }
__BRUR_EOF__

cat << '__BRUR_EOF__' > src/main.tsx
import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import App from "./App";
import "./index.css";

createRoot(document.getElementById("root")!).render(
  <StrictMode>
    <App />
  </StrictMode>
);
__BRUR_EOF__

cat << '__BRUR_EOF__' > src/types/chat.ts
export type AppView = "home" | "searching" | "chat";
export type UserMatchStatus = "idle" | "searching" | "matched";

export interface UserStateData {
  status: UserMatchStatus;
  sessionId: string | null;
  updatedAt: number;
  lastPartnerUid?: string | null;
}

export interface ChatMessage {
  id: string;
  senderId: string;
  text: string;
  createdAt: number;
}

export interface ChatSessionData {
  status: "active" | "ended";
  createdAt: number;
  endedAt?: number | null;
  endedBy?: string | null;
  endReason?: "left" | "next" | "partner_disconnected" | "ended" | null;
  participants: Record<string, boolean>;
  typing?: Record<string, boolean>;
}

export type ReportReason = "spam" | "harassment" | "inappropriate" | "other";
export type LegalDocType = "about" | "privacy" | "terms";
__BRUR_EOF__

cat << '__BRUR_EOF__' > src/lib/firebase.ts
import { initializeApp, type FirebaseApp } from "firebase/app";
import { getAuth, type Auth } from "firebase/auth";
import { getDatabase, type Database } from "firebase/database";

const firebaseConfig = {
  apiKey: import.meta.env.VITE_FIREBASE_API_KEY,
  authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN,
  databaseURL: import.meta.env.VITE_FIREBASE_DATABASE_URL,
  projectId: import.meta.env.VITE_FIREBASE_PROJECT_ID,
  storageBucket: import.meta.env.VITE_FIREBASE_STORAGE_BUCKET,
  messagingSenderId: import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID,
  appId: import.meta.env.VITE_FIREBASE_APP_ID,
};

export const isFirebaseConfigured = Boolean(
  firebaseConfig.apiKey &&
    firebaseConfig.authDomain &&
    firebaseConfig.databaseURL &&
    firebaseConfig.projectId &&
    firebaseConfig.appId
);

let app: FirebaseApp | null = null;
let auth: Auth | null = null;
let db: Database | null = null;

if (isFirebaseConfigured) {
  app = initializeApp(firebaseConfig);
  auth = getAuth(app);
  db = getDatabase(app);
}

export { app, auth, db };
__BRUR_EOF__

cat << '__BRUR_EOF__' > src/hooks/usePresenceAndAuth.ts
import { useEffect, useState } from "react";
import { onAuthStateChanged, signInAnonymously } from "firebase/auth";
import {
  onDisconnect,
  onValue,
  ref,
  serverTimestamp,
  set,
} from "firebase/database";
import { auth, db, isFirebaseConfigured } from "../lib/firebase";
import type { UserStateData } from "../types/chat";

interface UsePresenceReturn {
  uid: string | null;
  authReady: boolean;
  authError: string | null;
  onlineCount: number | null;
  userState: UserStateData | null;
}

export function usePresenceAndAuth(): UsePresenceReturn {
  const [uid, setUid] = useState<string | null>(null);
  const [authReady, setAuthReady] = useState(false);
  const [authError, setAuthError] = useState<string | null>(null);
  const [onlineCount, setOnlineCount] = useState<number | null>(null);
  const [userState, setUserState] = useState<UserStateData | null>(null);

  useEffect(() => {
    if (!isFirebaseConfigured || !auth || !db) {
      setAuthReady(true);
      setAuthError(
        "Firebase environment variables are not configured yet. Add them in Vercel Settings."
      );
      return;
    }

    const unsubAuth = onAuthStateChanged(auth, async (user) => {
      if (user) {
        setUid(user.uid);
        setAuthReady(true);
        setAuthError(null);
      } else {
        try {
          await signInAnonymously(auth);
        } catch (err) {
          console.error("Anonymous auth failed:", err);
          setAuthReady(true);
          setAuthError(
            "Unable to start anonymous session. Enable Anonymous Sign-in in Firebase."
          );
        }
      }
    });

    return () => unsubAuth();
  }, []);

  useEffect(() => {
    if (!db || !uid) return;

    const connectedRef = ref(db, ".info/connected");
    const presenceListRef = ref(db, "presence");
    const myPresenceRef = ref(db, `presence/${uid}`);
    const queueRef = ref(db, `matchQueue/${uid}`);
    const userStateRef = ref(db, `userStates/${uid}`);

    const unsubConnected = onValue(connectedRef, (snap) => {
      if (snap.val() === true) {
        onDisconnect(myPresenceRef).remove();
        onDisconnect(queueRef).remove();
        set(myPresenceRef, {
          online: true,
          joinedAt: serverTimestamp(),
        }).catch((err) => console.error("Presence write error:", err));
      }
    });

    const unsubOnlineCount = onValue(
      presenceListRef,
      (snap) => {
        const val = snap.val() as Record<string, unknown> | null;
        setOnlineCount(val ? Object.keys(val).length : 0);
      },
      () => setOnlineCount(null)
    );

    const unsubState = onValue(userStateRef, (snap) => {
      setUserState(snap.val() as UserStateData | null);
    });

    return () => {
      unsubConnected();
      unsubOnlineCount();
      unsubState();
    };
  }, [uid]);

  return { uid, authReady, authError, onlineCount, userState };
}
__BRUR_EOF__

cat << '__BRUR_EOF__' > src/hooks/useChatSession.ts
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
  const [actionLoading, setActionLoading] = useState(false);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const [rateLimitWarning, setRateLimitWarning] = useState<string | null>(null);

  const recentSendTimesRef = useRef<number[]>([]);
  const typingTimeoutRef = useRef<number | null>(null);
  const isTypingRef = useRef(false);
  const partnerOnlineSeenRef = useRef(false);

  const partnerUid = useMemo(() => {
    if (!session?.participants || !uid) return null;
    return Object.keys(session.participants).find((k) => k !== uid) ?? null;
  }, [session, uid]);

  useEffect(() => {
    partnerOnlineSeenRef.current = false;

    if (!db || !activeSessionId || !uid) {
      setSession(null);
      setMessages([]);
      setPartnerTyping(false);
      return;
    }

    const mySessionOnlineRef = ref(
      db,
      `sessions/${activeSessionId}/online/${uid}`
    );
    onDisconnect(mySessionOnlineRef).remove();
    set(mySessionOnlineRef, true).catch(() => {});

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
          setSession((prev) =>
            prev ? { ...prev, status: "ended", endReason: "ended" } : null
          );
          setPartnerTyping(false);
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
          } else if (partnerOnlineSeenRef.current) {
            partnerOnlineSeenRef.current = false;
            postApi("/api/end-session", {
              sessionId: activeSessionId,
              reason: "partner_disconnected",
            }).catch(() => {});
          }
          setPartnerTyping(Boolean(val.typing?.[otherUid]));
        } else {
          setPartnerTyping(false);
        }
      },
      (err) => {
        console.error("Session listener error:", err);
        setErrorMsg("Connection interrupted. Please try starting a new chat.");
      }
    );

    return () => {
      unsubSession();
    };
  }, [activeSessionId, uid]);

  const clearLocalSession = useCallback(() => {
    setSession(null);
    setMessages([]);
    setPartnerTyping(false);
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
    sendMessage,
  };
}
__BRUR_EOF__

cat << '__BRUR_EOF__' > src/components/Navbar.tsx
import { Info } from "lucide-react";
import type { LegalDocType } from "../types/chat";

interface NavbarProps {
  onlineCount: number | null;
  onOpenLegal: (doc: LegalDocType) => void;
  compact?: boolean;
}

export function Navbar({ onlineCount, onOpenLegal, compact = false }: NavbarProps) {
  return (
    <header className="w-full border-b border-white/10 bg-navy-950/90 backdrop-blur-md">
      <div className="mx-auto flex max-w-4xl items-center justify-between px-4 py-3.5 sm:px-6">
        <div className="flex items-center gap-2.5">
          <div className="flex h-8 w-8 items-center justify-center rounded-lg border border-white/15 bg-navy-850 text-xs font-bold tracking-tight text-white">
            BR
          </div>
          <div>
            <span className="text-sm font-semibold tracking-tight text-white sm:text-base">
              BRUR RandomChat
            </span>
            {!compact && (
              <p className="hidden text-[11px] text-slate-400 sm:block">
                Independent Student Project · Rangpur
              </p>
            )}
          </div>
        </div>

        <div className="flex items-center gap-3">
          <div
            className="flex items-center gap-2 rounded-full border border-white/10 bg-navy-900 px-3 py-1 text-xs text-slate-200"
            title="Real-time online users"
          >
            <span className="h-2 w-2 rounded-full bg-emerald-400" />
            <span className="tabular-nums font-medium">
              {onlineCount === null ? "—" : `${onlineCount} online`}
            </span>
          </div>

          <button
            type="button"
            onClick={() => onOpenLegal("about")}
            className="flex items-center gap-1.5 rounded-lg border border-white/10 bg-navy-900 px-2.5 py-1.5 text-xs font-medium text-slate-300 transition hover:border-white/25 hover:text-white"
            aria-label="About BRUR RandomChat"
          >
            <Info className="h-3.5 w-3.5" />
            <span className="hidden sm:inline">About</span>
          </button>
        </div>
      </div>
    </header>
  );
}
__BRUR_EOF__

cat << '__BRUR_EOF__' > src/components/Footer.tsx
import type { LegalDocType } from "../types/chat";

interface FooterProps {
  onOpenLegal?: (doc: LegalDocType) => void;
  compact?: boolean;
}

export function Footer({ onOpenLegal, compact = false }: FooterProps) {
  if (compact) {
    return (
      <footer className="w-full shrink-0 border-t border-white/10 bg-navy-950 px-3 py-1.5 pb-[max(0.4rem,env(safe-area-inset-bottom))] text-center">
        <p className="text-[11px] font-medium text-slate-200">
          Developed by AHAD | BRUR F&amp;B 17
        </p>
        <p className="text-[10px] text-slate-500">
          © 2026 AHAD. All Rights Reserved. · Independent Student Project
        </p>
      </footer>
    );
  }

  return (
    <footer className="w-full shrink-0 border-t border-white/10 bg-navy-950 py-5 pb-[max(1.25rem,env(safe-area-inset-bottom))]">
      <div className="mx-auto flex max-w-4xl flex-col items-center justify-between gap-4 px-4 text-center sm:flex-row sm:px-6 sm:text-left">
        <div className="space-y-1">
          <p className="text-xs font-semibold text-white">
            BRUR RandomChat · Made for students of Begum Rokeya University, Rangpur.
          </p>
          <p className="text-[11px] text-slate-400">
            An independent student project. Not officially affiliated with the university.
          </p>
          <p className="text-[11px] font-medium text-slate-200">
            Developed by AHAD | BRUR F&amp;B 17 · © 2026 AHAD. All Rights Reserved.
          </p>
        </div>

        {onOpenLegal && (
          <div className="flex items-center gap-4 text-xs text-slate-400">
            <button type="button" onClick={() => onOpenLegal("about")} className="hover:text-white">
              About
            </button>
            <button type="button" onClick={() => onOpenLegal("privacy")} className="hover:text-white">
              Privacy
            </button>
            <button type="button" onClick={() => onOpenLegal("terms")} className="hover:text-white">
              Terms
            </button>
          </div>
        )}
      </div>
    </footer>
  );
}
__BRUR_EOF__

cat << '__BRUR_EOF__' > src/components/HomeView.tsx
import { ArrowRight, MessageSquare, ShieldCheck, Shuffle } from "lucide-react";
import type { LegalDocType } from "../types/chat";

interface HomeViewProps {
  onlineCount: number | null;
  ageAccepted: boolean;
  onToggleAgeAccepted: (checked: boolean) => void;
  onStartChatting: () => void;
  onOpenLegal: (doc: LegalDocType) => void;
  disabled: boolean;
  loading: boolean;
  errorMsg: string | null;
}

export function HomeView({
  onlineCount,
  ageAccepted,
  onToggleAgeAccepted,
  onStartChatting,
  onOpenLegal,
  disabled,
  loading,
  errorMsg,
}: HomeViewProps) {
  return (
    <main className="mx-auto flex w-full max-w-4xl flex-1 flex-col justify-center px-4 py-10 sm:px-6 sm:py-14">
      <div className="animate-fade-in">
        <div className="mb-6 inline-flex flex-wrap items-center gap-2 rounded-full border border-white/15 bg-navy-900 px-3.5 py-1.5 text-xs text-slate-300">
          <span className="font-medium text-white">
            Made for students of Begum Rokeya University, Rangpur.
          </span>
        </div>

        <div className="max-w-2xl">
          <h1 className="text-4xl font-bold tracking-tight text-white sm:text-5xl">
            Meet Someone New.
          </h1>
          <p className="mt-4 text-base leading-relaxed text-slate-300 sm:text-lg">
            Connect with fellow students of Begum Rokeya University, Rangpur.
          </p>
          <p className="mt-2 text-xs text-slate-400">
            An independent student project. Not officially affiliated with the university.
          </p>
        </div>

        <div className="mt-8 max-w-lg rounded-2xl border border-white/10 bg-navy-900 p-5 sm:p-6">
          <div className="flex items-center justify-between border-b border-white/10 pb-4">
            <div className="flex items-center gap-2.5">
              <span className="relative flex h-2.5 w-2.5">
                <span className="absolute inline-flex h-full w-full animate-ping rounded-full bg-emerald-400 opacity-60" />
                <span className="relative inline-flex h-2.5 w-2.5 rounded-full bg-emerald-400" />
              </span>
              <span className="text-sm font-medium text-slate-200">
                {onlineCount === null
                  ? "Checking live presence..."
                  : `${onlineCount} ${onlineCount === 1 ? "person" : "people"} online right now`}
              </span>
            </div>
            <span className="text-xs text-slate-400">100% Anonymous</span>
          </div>

          <label className="mt-4 flex cursor-pointer items-start gap-3 text-xs leading-relaxed text-slate-300">
            <input
              type="checkbox"
              checked={ageAccepted}
              onChange={(e) => onToggleAgeAccepted(e.target.checked)}
              className="mt-0.5 h-4 w-4 rounded border-white/30 bg-navy-950 text-white accent-white"
            />
            <span>
              I confirm I am at least 18 years old and agree to the{" "}
              <button
                type="button"
                onClick={() => onOpenLegal("terms")}
                className="underline decoration-white/40 underline-offset-2 hover:text-white"
              >
                Terms of Service
              </button>{" "}
              and{" "}
              <button
                type="button"
                onClick={() => onOpenLegal("privacy")}
                className="underline decoration-white/40 underline-offset-2 hover:text-white"
              >
                Privacy Policy
              </button>
              .
            </span>
          </label>

          {errorMsg && (
            <div className="mt-4 rounded-xl border border-red-400/30 bg-red-950/40 px-3.5 py-2.5 text-xs text-red-200">
              {errorMsg}
            </div>
          )}

          <button
            type="button"
            disabled={disabled || loading || !ageAccepted}
            onClick={onStartChatting}
            className="mt-5 flex w-full items-center justify-center gap-2 rounded-xl bg-white px-5 py-3.5 text-sm font-semibold text-navy-950 transition hover:bg-slate-100 active:scale-[0.99] disabled:cursor-not-allowed disabled:opacity-45"
          >
            <span>{loading ? "Connecting..." : "Start Chatting"}</span>
            <ArrowRight className="h-4 w-4" />
          </button>
        </div>

        <div className="mt-10 grid gap-4 sm:grid-cols-3">
          <div className="rounded-2xl border border-white/10 bg-navy-900/70 p-5">
            <Shuffle className="h-5 w-5 text-white" />
            <h2 className="mt-3 text-sm font-semibold text-white">
              Instant Random Pairing
            </h2>
            <p className="mt-1.5 text-xs leading-relaxed text-slate-400">
              Tap Start Chatting to get matched one-on-one with another online student. No accounts or profiles needed.
            </p>
          </div>

          <div className="rounded-2xl border border-white/10 bg-navy-900/70 p-5">
            <MessageSquare className="h-5 w-5 text-white" />
            <h2 className="mt-3 text-sm font-semibold text-white">
              Ephemeral Text Chat
            </h2>
            <p className="mt-1.5 text-xs leading-relaxed text-slate-400">
              Real-time messaging with typing indicators. Conversations are cleared from our database as soon as a chat ends.
            </p>
          </div>

          <div className="rounded-2xl border border-white/10 bg-navy-900/70 p-5">
            <ShieldCheck className="h-5 w-5 text-white" />
            <h2 className="mt-3 text-sm font-semibold text-white">
              Built-in Safety Controls
            </h2>
            <p className="mt-1.5 text-xs leading-relaxed text-slate-400">
              Skip anytime with Next, block anyone to prevent future rematches, or report abusive behavior in one tap.
            </p>
          </div>
        </div>
      </div>
    </main>
  );
}
__BRUR_EOF__

cat << '__BRUR_EOF__' > src/components/SearchingView.tsx
import { Loader2, X } from "lucide-react";

interface SearchingViewProps {
  onCancel: () => void;
  loading: boolean;
}

export function SearchingView({ onCancel, loading }: SearchingViewProps) {
  return (
    <main className="mx-auto flex w-full max-w-md flex-1 flex-col items-center justify-center px-4 py-12 text-center">
      <div className="animate-fade-in w-full rounded-2xl border border-white/10 bg-navy-900 p-8">
        <div className="mx-auto flex h-14 w-14 items-center justify-center rounded-full border border-white/15 bg-navy-850">
          <Loader2 className="h-6 w-6 animate-spin text-white" />
        </div>

        <h2 className="mt-5 text-xl font-semibold tracking-tight text-white">
          Searching for someone...
        </h2>
        <p className="mt-2 text-sm leading-relaxed text-slate-400">
          Looking for another available student to pair you with. Stay on this page to connect automatically.
        </p>

        <button
          type="button"
          onClick={onCancel}
          disabled={loading}
          className="mt-6 inline-flex w-full items-center justify-center gap-2 rounded-xl border border-white/15 bg-navy-950 px-4 py-3 text-sm font-medium text-slate-200 transition hover:border-white/30 hover:text-white disabled:opacity-50"
        >
          <X className="h-4 w-4" />
          <span>Cancel</span>
        </button>
      </div>
    </main>
  );
}
__BRUR_EOF__

cat << '__BRUR_EOF__' > src/components/ChatView.tsx
import { useEffect, useRef, useState, type FormEvent } from "react";
import { Ban, Flag, LogOut, Send, SkipForward } from "lucide-react";
import type { ChatMessage, ChatSessionData } from "../types/chat";
import { Footer } from "./Footer";

interface ChatViewProps {
  uid: string;
  session: ChatSessionData | null;
  messages: ChatMessage[];
  partnerTyping: boolean;
  actionLoading: boolean;
  rateLimitWarning: string | null;
  errorMsg: string | null;
  onSendMessage: (text: string) => Promise<boolean>;
  onTyping: () => void;
  onNext: () => void;
  onLeave: () => void;
  onOpenReport: () => void;
  onOpenBlock: () => void;
}

function formatTime(ts: number): string {
  try {
    return new Date(ts).toLocaleTimeString([], {
      hour: "2-digit",
      minute: "2-digit",
    });
  } catch {
    return "";
  }
}

export function ChatView({
  uid,
  session,
  messages,
  partnerTyping,
  actionLoading,
  rateLimitWarning,
  errorMsg,
  onSendMessage,
  onTyping,
  onNext,
  onLeave,
  onOpenReport,
  onOpenBlock,
}: ChatViewProps) {
  const [draft, setDraft] = useState("");
  const scrollBottomRef = useRef<HTMLDivElement | null>(null);
  const inputRef = useRef<HTMLInputElement | null>(null);

  const isEnded = session?.status === "ended";

  useEffect(() => {
    scrollBottomRef.current?.scrollIntoView({ behavior: "smooth" });
  }, [messages.length, partnerTyping, isEnded]);

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    if (!draft.trim() || isEnded) return;
    const ok = await onSendMessage(draft);
    if (ok) {
      setDraft("");
      inputRef.current?.focus();
    }
  };

  const endStatusMessage = (() => {
    if (!isEnded) return null;
    if (session?.endReason === "partner_disconnected") {
      return "Stranger disconnected.";
    }
    if (session?.endedBy && session.endedBy !== uid) {
      return "Stranger has left the chat.";
    }
    return "You ended this conversation.";
  })();

  return (
    <div className="mx-auto flex h-[100dvh] w-full max-w-3xl flex-col bg-navy-950">
      <header className="flex shrink-0 items-center justify-between border-b border-white/10 bg-navy-900/95 px-3 py-3 backdrop-blur-md sm:px-5">
        <div className="flex items-center gap-2.5">
          <span
            className={`h-2.5 w-2.5 rounded-full ${
              isEnded ? "bg-slate-500" : "bg-emerald-400"
            }`}
          />
          <div>
            <p className="text-sm font-semibold text-white">
              {isEnded ? "Disconnected" : "Connected"}
            </p>
            <p className="text-[11px] text-slate-400">
              BRUR RandomChat · Anonymous
            </p>
          </div>
        </div>

        <div className="flex items-center gap-1.5 sm:gap-2">
          {!isEnded && (
            <>
              <button
                type="button"
                onClick={onOpenReport}
                disabled={actionLoading}
                title="Report user"
                className="flex items-center gap-1 rounded-lg border border-white/10 bg-navy-950 px-2.5 py-1.5 text-xs font-medium text-slate-300 transition hover:border-white/25 hover:text-white disabled:opacity-50"
              >
                <Flag className="h-3.5 w-3.5" />
                <span className="hidden sm:inline">Report</span>
              </button>
              <button
                type="button"
                onClick={onOpenBlock}
                disabled={actionLoading}
                title="Block user"
                className="flex items-center gap-1 rounded-lg border border-white/10 bg-navy-950 px-2.5 py-1.5 text-xs font-medium text-slate-300 transition hover:border-red-400/40 hover:text-red-200 disabled:opacity-50"
              >
                <Ban className="h-3.5 w-3.5" />
                <span className="hidden sm:inline">Block</span>
              </button>
            </>
          )}

          <button
            type="button"
            onClick={onNext}
            disabled={actionLoading}
            className="flex items-center gap-1 rounded-lg bg-white px-3 py-1.5 text-xs font-semibold text-navy-950 transition hover:bg-slate-200 disabled:opacity-50"
          >
            <SkipForward className="h-3.5 w-3.5" />
            <span>Next</span>
          </button>

          <button
            type="button"
            onClick={onLeave}
            disabled={actionLoading}
            className="flex items-center gap-1 rounded-lg border border-white/15 bg-navy-850 px-2.5 py-1.5 text-xs font-medium text-slate-200 transition hover:border-white/30 hover:text-white disabled:opacity-50"
          >
            <LogOut className="h-3.5 w-3.5" />
            <span className="hidden sm:inline">Leave Chat</span>
          </button>
        </div>
      </header>

      <div className="flex-1 overflow-y-auto px-3 py-4 sm:px-5">
        <div className="mx-auto flex max-w-2xl flex-col gap-2.5">
          <div className="my-2 text-center">
            <span className="inline-block rounded-full border border-white/10 bg-navy-900 px-3.5 py-1 text-xs text-slate-300">
              You are now connected with a random student. Say hello!
            </span>
          </div>

          {messages.map((msg) => {
            const isMine = msg.senderId === uid;
            return (
              <div
                key={msg.id}
                className={`animate-msg-in flex flex-col ${
                  isMine ? "items-end" : "items-start"
                }`}
              >
                <div
                  className={`max-w-[82%] break-words rounded-2xl px-3.5 py-2.5 text-sm leading-relaxed sm:max-w-[72%] ${
                    isMine
                      ? "rounded-br-sm bg-white text-navy-950"
                      : "rounded-bl-sm border border-white/10 bg-navy-850 text-white"
                  }`}
                >
                  <p className="whitespace-pre-wrap">{msg.text}</p>
                </div>
                <span className="mt-1 px-1 text-[10px] text-slate-500">
                  {formatTime(msg.createdAt)}
                </span>
              </div>
            );
          })}

          {partnerTyping && !isEnded && (
            <div className="animate-fade-in flex items-start">
              <div className="flex items-center gap-1 rounded-2xl rounded-bl-sm border border-white/10 bg-navy-850 px-3.5 py-3">
                <span className="typing-dot-1 h-1.5 w-1.5 rounded-full bg-slate-300" />
                <span className="typing-dot-2 h-1.5 w-1.5 rounded-full bg-slate-300" />
                <span className="typing-dot-3 h-1.5 w-1.5 rounded-full bg-slate-300" />
              </div>
            </div>
          )}

          {isEnded && (
            <div className="animate-fade-in my-4 rounded-2xl border border-white/10 bg-navy-900 p-4 text-center">
              <p className="text-sm font-medium text-slate-200">
                {endStatusMessage}
              </p>
              <div className="mt-3 flex items-center justify-center gap-2.5">
                <button
                  type="button"
                  onClick={onNext}
                  disabled={actionLoading}
                  className="inline-flex items-center gap-1.5 rounded-xl bg-white px-4 py-2 text-xs font-semibold text-navy-950 transition hover:bg-slate-200"
                >
                  <SkipForward className="h-3.5 w-3.5" />
                  <span>Find New Stranger</span>
                </button>
                <button
                  type="button"
                  onClick={onLeave}
                  disabled={actionLoading}
                  className="inline-flex items-center gap-1.5 rounded-xl border border-white/15 bg-navy-950 px-4 py-2 text-xs font-medium text-slate-200 transition hover:border-white/30 hover:text-white"
                >
                  <LogOut className="h-3.5 w-3.5" />
                  <span>Leave Chat</span>
                </button>
              </div>
            </div>
          )}

          <div ref={scrollBottomRef} />
        </div>
      </div>

      {(rateLimitWarning || errorMsg) && (
        <div className="mx-auto w-full max-w-2xl px-3 pb-1 sm:px-5">
          <div className="rounded-lg border border-amber-400/30 bg-amber-950/50 px-3 py-1.5 text-center text-xs text-amber-200">
            {rateLimitWarning || errorMsg}
          </div>
        </div>
      )}

      <form
        onSubmit={handleSubmit}
        className="shrink-0 border-t border-white/10 bg-navy-900/95 px-3 py-2.5 sm:px-5"
      >
        <div className="mx-auto flex max-w-2xl items-center gap-2">
          <input
            ref={inputRef}
            type="text"
            value={draft}
            disabled={isEnded}
            maxLength={1000}
            onChange={(e) => {
              setDraft(e.target.value);
              if (e.target.value.trim()) {
                onTyping();
              }
            }}
            placeholder={isEnded ? "Chat has ended" : "Type a message..."}
            className="flex-1 rounded-xl border border-white/15 bg-navy-950 px-4 py-2.5 text-sm text-white placeholder-slate-500 outline-none transition focus:border-white/40 disabled:cursor-not-allowed disabled:opacity-50"
          />
          <button
            type="submit"
            disabled={isEnded || !draft.trim()}
            aria-label="Send message"
            className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-white text-navy-950 transition hover:bg-slate-200 active:scale-95 disabled:cursor-not-allowed disabled:opacity-40"
          >
            <Send className="h-4 w-4" />
          </button>
        </div>
      </form>

      <Footer compact />
    </div>
  );
}
__BRUR_EOF__

cat << '__BRUR_EOF__' > src/components/ReportModal.tsx
import { useState, type FormEvent } from "react";
import { Flag, X } from "lucide-react";
import type { ReportReason } from "../types/chat";

interface ReportModalProps {
  open: boolean;
  loading: boolean;
  onClose: () => void;
  onSubmit: (reason: ReportReason, details: string, alsoBlock: boolean) => void;
}

const REASONS: { value: ReportReason; label: string }[] = [
  { value: "harassment", label: "Harassment or abusive language" },
  { value: "spam", label: "Spam or unsolicited links" },
  { value: "inappropriate", label: "Sexually explicit or harmful content" },
  { value: "other", label: "Other safety concern" },
];

export function ReportModal({ open, loading, onClose, onSubmit }: ReportModalProps) {
  const [reason, setReason] = useState<ReportReason>("harassment");
  const [details, setDetails] = useState("");
  const [alsoBlock, setAlsoBlock] = useState(true);

  if (!open) return null;

  const handleSubmit = (e: FormEvent) => {
    e.preventDefault();
    onSubmit(reason, details, alsoBlock);
  };

  return (
    <div className="fixed inset-0 z-50 flex items-end justify-center bg-black/70 p-0 backdrop-blur-sm sm:items-center sm:p-4">
      <div className="animate-fade-in w-full max-w-md rounded-t-2xl border border-white/15 bg-navy-900 p-5 sm:rounded-2xl sm:p-6">
        <div className="flex items-center justify-between">
          <div className="flex items-center gap-2">
            <Flag className="h-4 w-4 text-white" />
            <h3 className="text-base font-semibold text-white">Report User</h3>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-lg p-1 text-slate-400 hover:bg-navy-800 hover:text-white"
            aria-label="Close modal"
          >
            <X className="h-5 w-5" />
          </button>
        </div>

        <p className="mt-2 text-xs leading-relaxed text-slate-400">
          Reports help keep BRUR RandomChat safe. Only report metadata is saved—chat logs are not permanently stored.
        </p>

        <form onSubmit={handleSubmit} className="mt-4 space-y-3">
          <div className="space-y-2">
            {REASONS.map((item) => (
              <label
                key={item.value}
                className={`flex cursor-pointer items-center gap-3 rounded-xl border px-3.5 py-2.5 text-xs transition ${
                  reason === item.value
                    ? "border-white/40 bg-navy-850 text-white"
                    : "border-white/10 bg-navy-950 text-slate-300 hover:border-white/20"
                }`}
              >
                <input
                  type="radio"
                  name="reportReason"
                  value={item.value}
                  checked={reason === item.value}
                  onChange={() => setReason(item.value)}
                  className="accent-white"
                />
                <span>{item.label}</span>
              </label>
            ))}
          </div>

          <textarea
            rows={2}
            maxLength={300}
            value={details}
            onChange={(e) => setDetails(e.target.value)}
            placeholder="Optional details (max 300 chars)..."
            className="w-full rounded-xl border border-white/15 bg-navy-950 px-3.5 py-2 text-xs text-white placeholder-slate-500 outline-none focus:border-white/40"
          />

          <label className="flex cursor-pointer items-center gap-2.5 text-xs text-slate-300">
            <input
              type="checkbox"
              checked={alsoBlock}
              onChange={(e) => setAlsoBlock(e.target.checked)}
              className="h-4 w-4 accent-white"
            />
            <span>Also block this user and leave chat</span>
          </label>

          <div className="flex gap-2 pt-2">
            <button
              type="button"
              onClick={onClose}
              className="flex-1 rounded-xl border border-white/15 bg-navy-950 py-2.5 text-xs font-medium text-slate-300 hover:text-white"
            >
              Cancel
            </button>
            <button
              type="submit"
              disabled={loading}
              className="flex-1 rounded-xl bg-white py-2.5 text-xs font-semibold text-navy-950 hover:bg-slate-200 disabled:opacity-50"
            >
              {loading ? "Submitting..." : "Submit Report"}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}
__BRUR_EOF__

cat << '__BRUR_EOF__' > src/components/BlockConfirmModal.tsx
import { Ban, X } from "lucide-react";

interface BlockConfirmModalProps {
  open: boolean;
  loading: boolean;
  onClose: () => void;
  onConfirm: () => void;
}

export function BlockConfirmModal({ open, loading, onClose, onConfirm }: BlockConfirmModalProps) {
  if (!open) return null;

  return (
    <div className="fixed inset-0 z-50 flex items-end justify-center bg-black/70 p-0 backdrop-blur-sm sm:items-center sm:p-4">
      <div className="animate-fade-in w-full max-w-sm rounded-t-2xl border border-white/15 bg-navy-900 p-5 sm:rounded-2xl sm:p-6">
        <div className="flex items-center justify-between">
          <div className="flex items-center gap-2 text-white">
            <Ban className="h-4 w-4" />
            <h3 className="text-base font-semibold">Block This User?</h3>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-lg p-1 text-slate-400 hover:bg-navy-800 hover:text-white"
            aria-label="Close modal"
          >
            <X className="h-5 w-5" />
          </button>
        </div>

        <p className="mt-2.5 text-xs leading-relaxed text-slate-300">
          Blocking immediately ends this conversation and prevents the matching system from pairing you with this user again during your current session.
        </p>

        <div className="mt-5 flex gap-2">
          <button
            type="button"
            onClick={onClose}
            className="flex-1 rounded-xl border border-white/15 bg-navy-950 py-2.5 text-xs font-medium text-slate-300 hover:text-white"
          >
            Cancel
          </button>
          <button
            type="button"
            disabled={loading}
            onClick={onConfirm}
            className="flex-1 rounded-xl bg-white py-2.5 text-xs font-semibold text-navy-950 hover:bg-slate-200 disabled:opacity-50"
          >
            {loading ? "Blocking..." : "Block & End Chat"}
          </button>
        </div>
      </div>
    </div>
  );
}
__BRUR_EOF__

cat << '__BRUR_EOF__' > src/components/LegalAndAboutModal.tsx
import { X } from "lucide-react";
import type { LegalDocType } from "../types/chat";

interface LegalAndAboutModalProps {
  activeDoc: LegalDocType | null;
  onSelectDoc: (doc: LegalDocType) => void;
  onClose: () => void;
}

export function LegalAndAboutModal({ activeDoc, onSelectDoc, onClose }: LegalAndAboutModalProps) {
  if (!activeDoc) return null;

  return (
    <div className="fixed inset-0 z-50 flex items-end justify-center bg-black/75 p-0 backdrop-blur-sm sm:items-center sm:p-4">
      <div className="animate-fade-in flex max-h-[88dvh] w-full max-w-xl flex-col rounded-t-2xl border border-white/15 bg-navy-900 sm:rounded-2xl">
        <div className="flex items-center justify-between border-b border-white/10 px-5 py-4">
          <div className="flex gap-1.5">
            {(["about", "privacy", "terms"] as LegalDocType[]).map((tab) => (
              <button
                key={tab}
                type="button"
                onClick={() => onSelectDoc(tab)}
                className={`rounded-lg px-3 py-1.5 text-xs font-medium capitalize transition ${
                  activeDoc === tab
                    ? "bg-white text-navy-950"
                    : "bg-navy-950 text-slate-300 hover:text-white"
                }`}
              >
                {tab === "about" ? "About" : tab === "privacy" ? "Privacy Policy" : "Terms of Service"}
              </button>
            ))}
          </div>

          <button
            type="button"
            onClick={onClose}
            className="rounded-lg p-1 text-slate-400 hover:bg-navy-800 hover:text-white"
            aria-label="Close"
          >
            <X className="h-5 w-5" />
          </button>
        </div>

        <div className="overflow-y-auto px-5 py-5 text-xs leading-relaxed text-slate-300 sm:px-6">
          {activeDoc === "about" && (
            <div className="space-y-4">
              <div>
                <h3 className="text-base font-semibold text-white">BRUR RandomChat</h3>
                <p className="mt-1 text-slate-200">Made for students of Begum Rokeya University, Rangpur.</p>
                <p className="mt-1 text-slate-400">
                  An independent student project. Not officially affiliated with the university.
                </p>
              </div>

              <div className="rounded-xl border border-white/10 bg-navy-950 p-4">
                <p className="font-semibold text-white">How It Works</p>
                <p className="mt-1 text-slate-400">
                  BRUR RandomChat connects two online users at random for temporary one-on-one text chats without requiring accounts, passwords, student IDs, or personal profiles.
                </p>
              </div>

              <div className="rounded-xl border border-white/10 bg-navy-950 p-4">
                <p className="font-semibold text-white">Developer & Copyright</p>
                <p className="mt-1 text-slate-200">Developed by AHAD</p>
                <p className="text-slate-300">BRUR F&amp;B 17</p>
                <p className="mt-2 text-slate-400">© 2026 AHAD. All Rights Reserved.</p>
                <p className="mt-1 text-[11px] text-slate-500">
                  Copyright notice applies to original project code and materials authored by AHAD. Third-party libraries remain licensed under their respective open-source licenses.
                </p>
              </div>
            </div>
          )}

          {activeDoc === "privacy" && (
            <div className="space-y-3.5">
              <h3 className="text-base font-semibold text-white">Privacy Policy</h3>
              <p>
                <strong className="text-white">1. Zero Personal Information:</strong> We do not ask for your name, email address, phone number, student ID, or password.
              </p>
              <p>
                <strong className="text-white">2. Anonymous Session Tokens:</strong> Firebase Anonymous Authentication generates a temporary non-identifying UID in your browser solely for secure 1-on-1 matching.
              </p>
              <p>
                <strong className="text-white">3. Ephemeral Conversations:</strong> Messages are deleted automatically when a conversation ends or disconnects. We do not store private conversations indefinitely.
              </p>
              <p>
                <strong className="text-white">4. Safety & Abuse Prevention:</strong> Blocking and reporting store temporary anonymized UID references to prevent rematches and apply automated rate limits.
              </p>
            </div>
          )}

          {activeDoc === "terms" && (
            <div className="space-y-3.5">
              <h3 className="text-base font-semibold text-white">Terms of Service</h3>
              <p><strong className="text-white">1. Eligibility (18+):</strong> You must be at least 18 years old to use BRUR RandomChat.</p>
              <p><strong className="text-white">2. Independent Platform:</strong> BRUR RandomChat is an independent student-created project and is not affiliated with Begum Rokeya University, Rangpur.</p>
              <p><strong className="text-white">3. Community Conduct:</strong> Harassment, hate speech, threats, sexually explicit content, doxxing, spam, or illegal activity are strictly prohibited.</p>
              <p><strong className="text-white">4. Enforcement:</strong> Automated rate limits and temporary restrictions may be applied to sessions receiving multiple abuse reports.</p>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
__BRUR_EOF__

cat << '__BRUR_EOF__' > src/App.tsx
import { useEffect, useState } from "react";
import { BlockConfirmModal } from "./components/BlockConfirmModal";
import { ChatView } from "./components/ChatView";
import { Footer } from "./components/Footer";
import { HomeView } from "./components/HomeView";
import { LegalAndAboutModal } from "./components/LegalAndAboutModal";
import { Navbar } from "./components/Navbar";
import { ReportModal } from "./components/ReportModal";
import { SearchingView } from "./components/SearchingView";
import { useChatSession } from "./hooks/useChatSession";
import { usePresenceAndAuth } from "./hooks/usePresenceAndAuth";
import type { AppView, LegalDocType, ReportReason } from "./types/chat";

const AGE_KEY = "brur_rc_age_accepted";

export default function App() {
  const { uid, authReady, authError, onlineCount, userState } =
    usePresenceAndAuth();

  const [view, setView] = useState<AppView>("home");
  const [activeSessionId, setActiveSessionId] = useState<string | null>(null);
  const [ageAccepted, setAgeAccepted] = useState<boolean>(() => {
    try {
      return localStorage.getItem(AGE_KEY) === "true";
    } catch {
      return false;
    }
  });
  const [legalDoc, setLegalDoc] = useState<LegalDocType | null>(null);
  const [reportOpen, setReportOpen] = useState(false);
  const [blockOpen, setBlockOpen] = useState(false);
  const [toast, setToast] = useState<string | null>(null);

  const {
    session,
    messages,
    partnerUid,
    partnerTyping,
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
    sendMessage,
  } = useChatSession(uid, activeSessionId);

  const handleToggleAge = (checked: boolean) => {
    setAgeAccepted(checked);
    try {
      localStorage.setItem(AGE_KEY, String(checked));
    } catch {
      // ignore storage errors
    }
  };

  useEffect(() => {
    if (!userState) return;
    if (userState.status === "matched" && userState.sessionId) {
      setActiveSessionId(userState.sessionId);
      setView("chat");
    } else if (userState.status === "searching" && view === "home") {
      setView("searching");
    }
  }, [userState, view]);

  const showToast = (msg: string) => {
    setToast(msg);
    window.setTimeout(() => setToast(null), 3000);
  };

  const handleStartChatting = async () => {
    if (!uid || !ageAccepted) return;
    clearLocalSession();
    try {
      const res = await startMatching(null);
      if (res.status === "matched" && res.sessionId) {
        setActiveSessionId(res.sessionId);
        setView("chat");
      } else {
        setActiveSessionId(null);
        setView("searching");
      }
    } catch {
      setView("home");
    }
  };

  const handleCancelSearch = async () => {
    await cancelSearching();
    setActiveSessionId(null);
    setView("home");
  };

  const handleNext = async () => {
    const prevPartner = partnerUid;
    if (session?.status === "active") {
      await endActiveSession("next");
    }
    clearLocalSession();
    setActiveSessionId(null);
    setView("searching");
    try {
      const res = await startMatching(prevPartner);
      if (res.status === "matched" && res.sessionId) {
        setActiveSessionId(res.sessionId);
        setView("chat");
      }
    } catch {
      setView("home");
    }
  };

  const handleLeaveChat = async () => {
    if (session?.status === "active") {
      await endActiveSession("left");
    }
    clearLocalSession();
    setActiveSessionId(null);
    setView("home");
  };

  const handleConfirmBlock = async () => {
    await blockCurrentPartner();
    setBlockOpen(false);
    showToast("User blocked. You will not be matched with them again.");
  };

  const handleSubmitReport = async (
    reason: ReportReason,
    details: string,
    alsoBlock: boolean
  ) => {
    const ok = await reportCurrentPartner(reason, details, alsoBlock);
    if (ok) {
      setReportOpen(false);
      showToast(
        alsoBlock
          ? "Report submitted and user blocked."
          : "Report submitted. Thank you for helping keep the community safe."
      );
    }
  };

  if (view === "chat" && uid) {
    return (
      <>
        <ChatView
          uid={uid}
          session={session}
          messages={messages}
          partnerTyping={partnerTyping}
          actionLoading={actionLoading}
          rateLimitWarning={rateLimitWarning}
          errorMsg={errorMsg}
          onSendMessage={sendMessage}
          onTyping={handleInputTyping}
          onNext={handleNext}
          onLeave={handleLeaveChat}
          onOpenReport={() => setReportOpen(true)}
          onOpenBlock={() => setBlockOpen(true)}
        />
        <ReportModal
          open={reportOpen}
          loading={actionLoading}
          onClose={() => setReportOpen(false)}
          onSubmit={handleSubmitReport}
        />
        <BlockConfirmModal
          open={blockOpen}
          loading={actionLoading}
          onClose={() => setBlockOpen(false)}
          onConfirm={handleConfirmBlock}
        />
        {toast && (
          <div className="fixed bottom-24 left-1/2 z-50 -translate-x-1/2 rounded-xl border border-white/15 bg-navy-850 px-4 py-2 text-xs text-white shadow-lg">
            {toast}
          </div>
        )}
      </>
    );
  }

  return (
    <div className="flex min-h-[100dvh] flex-col bg-navy-950 text-white">
      <Navbar
        onlineCount={onlineCount}
        onOpenLegal={(doc) => setLegalDoc(doc)}
        compact={view === "searching"}
      />

      {view === "searching" ? (
        <SearchingView onCancel={handleCancelSearch} loading={actionLoading} />
      ) : (
        <HomeView
          onlineCount={onlineCount}
          ageAccepted={ageAccepted}
          onToggleAgeAccepted={handleToggleAge}
          onStartChatting={handleStartChatting}
          onOpenLegal={(doc) => setLegalDoc(doc)}
          disabled={!authReady || !uid}
          loading={actionLoading}
          errorMsg={authError || errorMsg}
        />
      )}

      <Footer onOpenLegal={(doc) => setLegalDoc(doc)} />

      <LegalAndAboutModal
        activeDoc={legalDoc}
        onSelectDoc={(doc) => {
          setErrorMsg(null);
          setLegalDoc(doc);
        }}
        onClose={() => setLegalDoc(null)}
      />

      {toast && (
        <div className="fixed bottom-6 left-1/2 z-50 -translate-x-1/2 rounded-xl border border-white/15 bg-navy-850 px-4 py-2 text-xs text-white shadow-lg">
          {toast}
        </div>
      )}
    </div>
  );
}
__BRUR_EOF__

cat << '__BRUR_EOF__' > api/_firebaseAdmin.ts
import { cert, getApps, initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { getDatabase } from "firebase-admin/database";
import type { VercelRequest } from "@vercel/node";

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

export function getAdminServices() {
  const app = getAdminApp();
  return {
    adminAuth: getAuth(app),
    adminDb: getDatabase(app),
  };
}

export async function verifyUidFromRequest(
  req: VercelRequest
): Promise<string | null> {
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
__BRUR_EOF__

cat << '__BRUR_EOF__' > api/match.ts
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
__BRUR_EOF__

cat << '__BRUR_EOF__' > api/cancel.ts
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
__BRUR_EOF__

cat << '__BRUR_EOF__' > api/end-session.ts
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
__BRUR_EOF__

cat << '__BRUR_EOF__' > api/block.ts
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
__BRUR_EOF__

cat << '__BRUR_EOF__' > api/report.ts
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
__BRUR_EOF__

cat << '__BRUR_EOF__' > README.md
# BRUR RandomChat

An anonymous, mobile-first 1-on-1 random text chat web app made for students of **Begum Rokeya University, Rangpur (BRUR)**.

> **Disclaimer:** Independent student project. Not officially affiliated with Begum Rokeya University, Rangpur.

- **Developed by:** AHAD
- **Affiliation:** BRUR F&B 17
- **Copyright:** © 2026 AHAD. All Rights Reserved.

## Open-Source Licenses & AI Notice
Original project code and content are © 2026 AHAD. Third-party dependencies remain under their own licenses:
- React / Vite / Tailwind CSS / PostCSS (MIT)
- TypeScript / Firebase JS SDK / Firebase Admin SDK (Apache 2.0)
- Lucide React (ISC)
- AI-assisted boilerplate or documentation snippets remain subject to platform terms and applicable law.

## Free Architecture ($0, No Billing Card Required)
- **Frontend & Serverless Backend API:** Vercel Hobby Plan (Free)
- **Anonymous Auth & Realtime Database:** Firebase Spark Plan (Free, up to 100 simultaneous live connections)

## Setup & Two-User Testing Checklist
1. Enable Firebase Anonymous Auth and Realtime Database (Singapore `asia-southeast1`), then paste `database.rules.json` into Realtime Database → Rules → Publish.
2. Add all `VITE_FIREBASE_*` keys and `FIREBASE_SERVICE_ACCOUNT_JSON` into Vercel Environment Variables and deploy.
3. Add your Vercel domain to Firebase → Authentication → Settings → Authorized domains.
4. Test live on two separate devices/browsers (matching, messaging, typing indicator, Next, Leave Chat, Block, Report, and automatic message cleanup) before sharing publicly.
__BRUR_EOF__

echo "✅ All BRUR RandomChat files created successfully!"
