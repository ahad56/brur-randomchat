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
