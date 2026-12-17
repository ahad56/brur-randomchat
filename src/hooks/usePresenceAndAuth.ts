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
          await signInAnonymously(auth!);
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
