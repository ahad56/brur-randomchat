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
