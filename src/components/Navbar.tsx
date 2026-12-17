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
