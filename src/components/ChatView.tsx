import { useEffect, useRef, useState, type FormEvent } from "react";
import { Ban, Flag, Loader2, LogOut, Send, SkipForward } from "lucide-react";
import type { ChatMessage, ChatSessionData } from "../types/chat";
import { Footer } from "./Footer";

const REACTION_EMOJIS = ["❤️", "😂", "🐸", "👍", "😮", "😢", "🔥"];

interface PickerState {
  msgId: string;
  top: number;
  left?: number;
  right?: number;
}

interface ChatViewProps {
  uid: string;
  session: ChatSessionData | null;
  messages: ChatMessage[];
  partnerTyping: boolean;
  partnerReconnecting?: boolean;
  actionLoading: boolean;
  rateLimitWarning: string | null;
  errorMsg: string | null;
  onSendMessage: (text: string) => Promise<boolean>;
  onToggleReaction: (messageId: string, emoji: string) => void;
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
  partnerReconnecting = false,
  actionLoading,
  rateLimitWarning,
  errorMsg,
  onSendMessage,
  onToggleReaction,
  onTyping,
  onNext,
  onLeave,
  onOpenReport,
  onOpenBlock,
}: ChatViewProps) {
  const [draft, setDraft] = useState("");
  const [picker, setPicker] = useState<PickerState | null>(null);
  const scrollBottomRef = useRef<HTMLDivElement | null>(null);
  const inputRef = useRef<HTMLInputElement | null>(null);
  const pressTimerRef = useRef<number | null>(null);

  const isEnded = session?.status === "ended";

  useEffect(() => {
    scrollBottomRef.current?.scrollIntoView({ behavior: "smooth" });
  }, [messages.length, partnerTyping, isEnded]);

  useEffect(() => {
    if (isEnded) setPicker(null);
  }, [isEnded]);

  const openPickerForElement = (
    msgId: string,
    isMine: boolean,
    el: HTMLElement
  ) => {
    const rect = el.getBoundingClientRect();
    const pickerHeight = 50;
    const safeBottomLimit = window.innerHeight - 90;
    const top =
      rect.bottom + 6 + pickerHeight <= safeBottomLimit
        ? rect.bottom + 6
        : Math.max(66, rect.top - pickerHeight - 6);

    if (isMine) {
      setPicker({
        msgId,
        top,
        right: Math.max(12, window.innerWidth - rect.right),
      });
    } else {
      setPicker({
        msgId,
        top,
        left: Math.max(12, rect.left),
      });
    }
  };

  const cancelLongPress = () => {
    if (pressTimerRef.current) {
      window.clearTimeout(pressTimerRef.current);
      pressTimerRef.current = null;
    }
  };

  const startLongPress = (
    msgId: string,
    isMine: boolean,
    el: HTMLElement
  ) => {
    if (isEnded) return;
    cancelLongPress();
    pressTimerRef.current = window.setTimeout(() => {
      pressTimerRef.current = null;
      if (typeof navigator !== "undefined" && navigator.vibrate) {
        navigator.vibrate(15);
      }
      openPickerForElement(msgId, isMine, el);
    }, 420);
  };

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

  const activePickerMsg = picker
    ? messages.find((m) => m.id === picker.msgId)
    : null;

  return (
    <div className="mx-auto flex h-[100dvh] w-full max-w-3xl flex-col bg-navy-950">
      <header className="flex shrink-0 items-center justify-between border-b border-white/10 bg-navy-900/95 px-3 py-3 backdrop-blur-md sm:px-5">
        <div className="flex items-center gap-2.5">
          <span
            className={`h-2.5 w-2.5 rounded-full ${
              isEnded
                ? "bg-slate-500"
                : partnerReconnecting
                ? "animate-pulse bg-amber-400"
                : "bg-emerald-400"
            }`}
          />
          <div>
            <p className="text-sm font-semibold text-white">
              {isEnded
                ? "Disconnected"
                : partnerReconnecting
                ? "Waiting for partner..."
                : "Connected"}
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
        <div className="mx-auto flex max-w-2xl flex-col gap-3">
          <div className="my-2 text-center">
            <span className="inline-block rounded-full border border-white/10 bg-navy-900 px-3.5 py-1 text-xs text-slate-300">
              Connected with a random student. Press &amp; hold any message to react.
            </span>
          </div>

          {messages.map((msg) => {
            const isMine = msg.senderId === uid;
            const myReaction = msg.reactions?.[uid];
            const reactionEntries = Object.values(msg.reactions ?? {});
            const grouped = reactionEntries.reduce<Record<string, number>>(
              (acc, emoji) => {
                acc[emoji] = (acc[emoji] || 0) + 1;
                return acc;
              },
              {}
            );
            const hasReactions = Object.keys(grouped).length > 0;
            const isSelected = picker?.msgId === msg.id && !isEnded;

            return (
              <div
                key={msg.id}
                className={`animate-msg-in flex flex-col ${
                  isMine ? "items-end" : "items-start"
                }`}
              >
                <div
                  onTouchStart={(e) =>
                    startLongPress(msg.id, isMine, e.currentTarget)
                  }
                  onTouchEnd={cancelLongPress}
                  onTouchCancel={cancelLongPress}
                  onTouchMove={cancelLongPress}
                  onMouseDown={(e) =>
                    startLongPress(msg.id, isMine, e.currentTarget)
                  }
                  onMouseUp={cancelLongPress}
                  onMouseLeave={cancelLongPress}
                  onContextMenu={(e) => {
                    if (!isEnded) {
                      e.preventDefault();
                      openPickerForElement(msg.id, isMine, e.currentTarget);
                    }
                  }}
                  style={{ WebkitTouchCallout: "none" }}
                  className={`select-none max-w-[82%] break-words rounded-2xl px-3.5 py-2.5 text-sm leading-relaxed transition sm:max-w-[72%] ${
                    isSelected ? "scale-[0.97] ring-2 ring-white/50" : ""
                  } ${
                    isMine
                      ? "rounded-br-sm bg-white text-navy-950"
                      : "rounded-bl-sm border border-white/10 bg-navy-850 text-white"
                  }`}
                >
                  <p className="whitespace-pre-wrap">{msg.text}</p>
                </div>

                {hasReactions && (
                  <div
                    className={`-mt-1.5 z-10 flex flex-wrap gap-1 ${
                      isMine ? "pr-2" : "pl-2"
                    }`}
                  >
                    {Object.entries(grouped).map(([emoji, count]) => (
                      <button
                        key={emoji}
                        type="button"
                        disabled={isEnded}
                        onClick={() => onToggleReaction(msg.id, emoji)}
                        className={`inline-flex items-center gap-1 rounded-full border px-2 py-0.5 text-xs shadow-sm transition ${
                          myReaction === emoji
                            ? "border-white/40 bg-navy-800 text-white"
                            : "border-white/15 bg-navy-900 text-slate-200"
                        }`}
                      >
                        <span>{emoji}</span>
                        {count > 1 && (
                          <span className="text-[10px] font-medium">
                            {count}
                          </span>
                        )}
                      </button>
                    ))}
                  </div>
                )}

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

      {/* Waiting / Reconnecting Popup */}
      {partnerReconnecting && !isEnded && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/70 p-4 backdrop-blur-sm">
          <div className="animate-fade-in w-full max-w-sm rounded-2xl border border-white/15 bg-navy-900 p-6 text-center shadow-2xl">
            <div className="mx-auto flex h-14 w-14 items-center justify-center rounded-full border border-amber-400/30 bg-navy-850">
              <Loader2 className="h-7 w-7 animate-spin text-amber-400" />
            </div>

            <p className="mt-4 text-sm font-semibold leading-relaxed text-white">
              অপর পাশের ব্যক্তিটি তার BF/GF কে সময় দিতে গিয়েছে, দয়া করে একটু অপেক্ষা করুন।
            </p>
            <p className="mt-2 text-xs leading-relaxed text-slate-400">
              ফিরে এলেই চ্যাট আবার চালু হয়ে যাবে (অপেক্ষা করা হচ্ছে)...
            </p>

            <div className="mt-5 flex gap-2.5">
              <button
                type="button"
                onClick={onNext}
                disabled={actionLoading}
                className="flex flex-1 items-center justify-center gap-1.5 rounded-xl bg-white py-2.5 text-xs font-semibold text-navy-950 transition hover:bg-slate-200 disabled:opacity-50"
              >
                <SkipForward className="h-3.5 w-3.5" />
                <span>Next</span>
              </button>
              <button
                type="button"
                onClick={onLeave}
                disabled={actionLoading}
                className="flex flex-1 items-center justify-center gap-1.5 rounded-xl border border-white/15 bg-navy-950 py-2.5 text-xs font-medium text-slate-200 transition hover:border-white/30 hover:text-white disabled:opacity-50"
              >
                <LogOut className="h-3.5 w-3.5" />
                <span>Leave</span>
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Floating Emoji Reaction Bar positioned directly under the pressed message */}
      {picker && !isEnded && !partnerReconnecting && (
        <>
          <div
            className="fixed inset-0 z-40 bg-black/35"
            onClick={() => setPicker(null)}
          />
          <div
            style={{
              top: `${picker.top}px`,
              ...(picker.left !== undefined ? { left: `${picker.left}px` } : {}),
              ...(picker.right !== undefined
                ? { right: `${picker.right}px` }
                : {}),
            }}
            className="animate-fade-in fixed z-50 flex max-w-[calc(100vw-24px)] items-center gap-1 rounded-full border border-white/20 bg-navy-900 px-2.5 py-1.5 shadow-2xl"
          >
            {REACTION_EMOJIS.map((emoji) => {
              const selected = activePickerMsg?.reactions?.[uid] === emoji;
              return (
                <button
                  key={emoji}
                  type="button"
                  onClick={() => {
                    const targetId = picker.msgId;
                    setPicker(null);
                    onToggleReaction(targetId, emoji);
                  }}
                  className={`flex h-9 w-9 items-center justify-center rounded-full text-xl transition active:scale-90 ${
                    selected ? "bg-white/25" : "hover:bg-white/10"
                  }`}
                >
                  {emoji}
                </button>
              );
            })}
          </div>
        </>
      )}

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
