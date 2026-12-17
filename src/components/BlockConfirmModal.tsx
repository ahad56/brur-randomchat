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
