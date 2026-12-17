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
