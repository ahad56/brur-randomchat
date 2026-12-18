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
          partnerReconnecting={partnerReconnecting}
          actionLoading={actionLoading}
          rateLimitWarning={rateLimitWarning}
          errorMsg={errorMsg}
          onSendMessage={sendMessage}
          onToggleReaction={toggleReaction}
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
