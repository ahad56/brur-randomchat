export type AppView = "home" | "searching" | "chat";
export type UserMatchStatus = "idle" | "searching" | "matched";

export interface UserStateData {
  status: UserMatchStatus;
  sessionId: string | null;
  updatedAt: number;
  lastPartnerUid?: string | null;
}

export interface ChatMessage {
  id: string;
  senderId: string;
  text: string;
  createdAt: number;
  reactions?: Record<string, string>;
}

export interface ChatSessionData {
  status: "active" | "ended";
  createdAt: number;
  endedAt?: number | null;
  endedBy?: string | null;
  endReason?: "left" | "next" | "partner_disconnected" | "ended" | null;
  participants: Record<string, boolean>;
  typing?: Record<string, boolean>;
}

export type ReportReason = "spam" | "harassment" | "inappropriate" | "other";
export type LegalDocType = "about" | "privacy" | "terms";
