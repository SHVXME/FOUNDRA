# FOUNDRA — Campus Lost & Found

**Tagline:** Lost it. Find it. Return it.

A premium, responsive starter project for a university lost-and-found community. Built with Next.js App Router, TypeScript, Tailwind CSS and Supabase.

## What's included

- Premium responsive landing page and FOUNDRA visual identity
- Community listings with search, status and category filters (sample data)
- Lost/found report form with university email-domain validation
- Supabase email/password sign-up and login
- Basic signed-in dashboard shell
- Supabase SQL schema for profiles, items, images, claims, handovers, REP transactions, notifications and admin audit logs
- Row-level security starter policies

## Screenshots

### Homepage
![FOUNDRA Homepage](docs/screenshots/homepage.png)

### Items Discovery
![FOUNDRA Items](docs/screenshots/items.png)

### Report an Item
![FOUNDRA Report](docs/screenshots/report.png)

### Dashboard
![FOUNDRA Dashboard](docs/screenshots/dashboard.png)

## Requirements

- Node.js 20.9+
- A Supabase project (free tier is enough to start)

## Run locally

1. Extract the ZIP and open the `foundra` folder in VS Code.
2. Install packages:

   ```bash
   npm install
   ```

3. Copy `.env.example` to `.env.local` and fill in your Supabase Project URL and anon key. Set the university name and allowed email domains.
4. In Supabase → SQL Editor, run `supabase/schema.sql`.
5. Start the app:

   ```bash
   npm run dev
   ```

6. Open http://localhost:3000.

## Configure your university

In `.env.local`:

```env
NEXT_PUBLIC_SUPABASE_URL=https://YOUR_PROJECT.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
NEXT_PUBLIC_UNIVERSITY_NAME=Your University
NEXT_PUBLIC_UNIVERSITY_EMAIL_DOMAINS=university.edu,students.university.edu
```

Use the exact email domains your university issues. For a production deployment, also enforce domain verification in a server-side signup flow / Supabase Auth hook. Client-side domain checks are only a convenience, not a security boundary.

## Important implementation status

This is a runnable MVP foundation, not yet a production-ready campus platform. Sample listings are currently local demo data. Authentication is connected when Supabase credentials are supplied; reporting writes to the `items` table for signed-in users. The next implementation stage should add:

1. Server-enforced university domain verification and campus membership.
2. Supabase Storage image upload with strict file-type/size policies.
3. Private claim workflow with finder decision and admin escalation.
4. Dual-confirmation handover and server-side, idempotent REP awarding.
5. Admin dashboard, notifications/realtime, moderation and audit tools.
6. Campus map, match suggestions and production monitoring.

## Security notes

- Never put a Supabase service-role key in browser environment variables.
- Do not expose private claim proof, personal phone numbers, student IDs or contact details in public listing queries.
- Do not award REP from client-side code. Use a protected server-side function only after verified handover.
- Review and extend all RLS policies before production. Admin operations must use server-side role checks and audit logging.
- Use safe public campus handover points. Escalate sensitive/high-value items to campus security.

## Suggested next step

Deploy the starter to Vercel after the Supabase configuration works locally. Set the same environment variables in Vercel Project Settings.

## Return confirmation and Found Archive

FOUNDRA is designed around lost-item recovery. The primary browse filter starts on **Lost** reports. When a report creator accepts a response, the database opens a handover record. The finder and owner must each confirm independently:

- Finder confirms that the item was handed over.
- Owner confirms that the item was received.
- The item status changes to `returned` and a `found_archive` record is created only after both confirmations.
- If only one person confirms, the report remains active and waits for the other confirmation.

The Supabase schema provides two authenticated RPC functions:

- `review_item_claim(p_claim_id, p_accept)` — report creator accepts/rejects a claim; acceptance creates the handover record.
- `confirm_item_handover(p_handover_id)` — either participant records their own confirmation; both are required for archival.

Call these functions from trusted authenticated app flows. Do not set confirmation flags, item return status, archive rows, or REP rewards directly from browser code. Add admin dispute-resolution tooling and server-side REP awarding before production launch.

## Lost-item search, collection requests and private returns

The updated discovery page is designed around the owner searching for an item they lost. Search supports item name/keywords, report type, category, colour, location and time period. A matching found listing can show a safe campus-member profile summary (name, role, department/programme and study year) without exposing private email, phone number, student ID or home address.

### Collection workflow

1. A signed-in owner opens a found-item listing and submits a **Request to collect** action.
2. The finder/listing creator receives an in-app notification and can accept or decline.
3. When accepted, FOUNDRA creates a private conversation for the two participants. They can coordinate a safe public campus handover point.
4. The full product can add WebRTC voice calling using a signalling service and TURN infrastructure. The schema includes call-session metadata, but it does not itself provide a working voice-call service.
5. After the physical handover, the finder selects **Finder confirmation** and the owner selects **Receiver confirmation**. These approvals are independent.
6. Only when both confirmations are recorded does the report become returned and a Found Archive record get created.
7. The Found Archive is searchable by the involved owner and finder (and authorised university administrators), not publicly searchable by everyone.

### Database additions

The schema now includes richer item properties, private conversations, conversation members, messages, call-session metadata, collection-request notifications and participant-only archive access. The `get_member_public_profile` function returns only a safe profile summary to signed-in members of the same campus. Do not add phone numbers, student IDs or private email addresses to public item queries.

The HTML preview contains interactive demo controls for filters, item detail, request/accept, chat, simulated call initiation and archive search. Those interactions are illustrative only. Real-time chat, voice calling, live notifications, authenticated request actions and end-to-end archive access controls must be connected and tested against Supabase before deployment.

---

## Developer

**SHVXME**

Project: FOUNDRA — Campus Lost & Found

GitHub: https://github.com/SHVXME

**Lost it. Find it. Return it.**