# BRUR RandomChat

An anonymous, mobile-first 1-on-1 random text chat web app made for students of **Begum Rokeya University, Rangpur (BRUR)**.

> **Disclaimer:** Independent student project. Not officially affiliated with Begum Rokeya University, Rangpur.

- **Developed by:** AHAD
- **Affiliation:** BRUR F&B 17
- **Copyright:** © 2026 AHAD. All Rights Reserved.

## Open-Source Licenses & AI Notice
Original project code and content are © 2026 AHAD. Third-party dependencies remain under their own licenses:
- React / Vite / Tailwind CSS / PostCSS (MIT)
- TypeScript / Firebase JS SDK / Firebase Admin SDK (Apache 2.0)
- Lucide React (ISC)
- AI-assisted boilerplate or documentation snippets remain subject to platform terms and applicable law.

## Free Architecture ($0, No Billing Card Required)
- **Frontend & Serverless Backend API:** Vercel Hobby Plan (Free)
- **Anonymous Auth & Realtime Database:** Firebase Spark Plan (Free, up to 100 simultaneous live connections)

## Setup & Two-User Testing Checklist
1. Enable Firebase Anonymous Auth and Realtime Database (Singapore `asia-southeast1`), then paste `database.rules.json` into Realtime Database → Rules → Publish.
2. Add all `VITE_FIREBASE_*` keys and `FIREBASE_SERVICE_ACCOUNT_JSON` into Vercel Environment Variables and deploy.
3. Add your Vercel domain to Firebase → Authentication → Settings → Authorized domains.
4. Test live on two separate devices/browsers (matching, messaging, typing indicator, Next, Leave Chat, Block, Report, and automatic message cleanup) before sharing publicly.
