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
