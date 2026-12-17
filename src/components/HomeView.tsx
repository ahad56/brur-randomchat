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
