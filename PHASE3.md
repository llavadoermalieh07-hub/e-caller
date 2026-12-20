# E-Caller Phase 3 — Real Calling (Telnyx)

Code is ready. Real calls turn on after the steps below. Until then the app
says plainly that calling/SMS is not set up yet — it never fakes a call.

## What already works in code

- Dialer outbound flow: connecting → ringing → in-call, timer, mute / hold /
  speaker wired to the Telnyx WebRTC SDK, end call.
- Incoming call screen with Answer / Decline, driven by Telnyx events.
- Contacts load/save in Supabase (refresh keeps them).
- Call history logs to Supabase `calls` when a call ends
  (direction, number, duration, status).
- Callbox SMS composer saves to Supabase `messages`; sending waits for the
  SMS backend below, saved as `not_sent` until then.
- IVR choices save to Supabase `ivr_settings`; test routing still works.
- Number requests save to Supabase `virtual_numbers` as Pending.

## Step 0 — Update the database (free, 1 minute)

Supabase Dashboard → SQL Editor → New query → paste the whole
`supabase/schema.sql` → Run. It only adds new tables/columns; safe to re-run.

## Step 1 — Buy the US test number (about $1/month)

1. Open portal.telnyx.com and log in (account is already Verified).
2. Numbers → Buy Numbers → country United States → pick a number with
   Voice + SMS features → Buy. It is charged to the Telnyx balance.
3. Write the number down in E.164 format, e.g. `+14155550123`.
   Do not send any API key or password in chat.

## Step 2 — Create the SIP connection + credential (free)

1. Telnyx portal → Voice → SIP Connections → Add SIP Connection →
   choose **Credentials** connection, name it `E-Caller`.
2. Create an **Outbound Voice Profile** (Voice → Outbound Voice Profiles),
   allow United States (and Philippines only if you accept ~$0.30+/min),
   and assign it to the E-Caller SIP connection.
3. On the SIP connection, create a **Credential**: this gives a SIP
   username and password. Copy them yourself; never screenshot or send
   the password in chat.
4. Assign the bought number to this SIP connection
   (Numbers → your number → Voice connection = E-Caller) so incoming
   calls ring in the app.
5. For SMS later: Messaging → Messaging Profiles → create one, assign the
   number to it.

## Step 3 — Give the app the credential (local test only)

Non-secret parts can live in Supabase: in the `telnyx_settings` table add
your row with `caller_number` = your US number and `sip_username` = the
SIP username. The password never goes in the database, git, or chat.

For the first laptop test, pass secrets only at run time from
`my_first_app`:

```
..\flutter\bin\flutter run -d chrome --dart-define=TELNYX_SIP_USER=your_sip_username --dart-define=TELNYX_SIP_PASSWORD=your_sip_password --dart-define=TELNYX_CALLER_NUMBER=+14155550123
```

Replace the three values with yours. This is for local testing only:
before real customers use E-Caller, a Supabase Edge Function will mint a
short-lived Telnyx JWT server-side (the app already supports
`TELNYX_TOKEN`), so no long-lived password ships in the app.

## Step 4 — Test

1. Log in to E-Caller, add load if balance is zero, open Dialer.
   The info card should say "Telnyx calling is set up."
2. Call a US number first (cheapest). Allow microphone access in Chrome.
   You should see Connecting → Ringing → In call with the timer running.
3. End the call; it appears in Call History and in Supabase `calls`.
4. Call your US number from another phone while E-Caller is open:
   the incoming call screen should appear; test Answer and Decline.
5. Add a contact, refresh the page: the contact is still there.

## SMS (outbound + inbound)

SMS needs a backend because the Telnyx API key must never be in the app.
Two Supabase Edge Functions are ready in this repo:

- `supabase/functions/send-sms/index.ts` — outbound. The app calls it;
  no dart-define flag is needed anymore.
- `supabase/functions/sms-webhook/index.ts` — inbound. Telnyx posts
  received SMS here and they land in Callbox.

Your real number is **+1 214-807-4898** (`+12148074898`).

### Deploy steps (Supabase dashboard, free)

1. Supabase Dashboard → **Edge Functions** → **Deploy a new function**
   → name it exactly `send-sms` → paste the whole
   `supabase/functions/send-sms/index.ts` → **Deploy**.
   Leave **Verify JWT ON** for this one.
2. Deploy a second function named exactly `sms-webhook` → paste
   `supabase/functions/sms-webhook/index.ts` → **Deploy**.
   Turn **Verify JWT OFF** for this one (Telnyx has no Supabase login).
3. Edge Functions → **Secrets** → add:
   - `TELNYX_API_KEY` — from Telnyx portal → API Keys. Type it only
     here; never send it in chat or screenshot it.
   - `TELNYX_MESSAGING_PROFILE_ID` — from Telnyx portal → Messaging →
     Messaging Profiles → your profile (the ID shown on its page).
   - `TELNYX_PUBLIC_KEY` — Telnyx portal → API Keys → Public Key.
     This lets the webhook verify Telnyx really sent each SMS.
4. Telnyx portal → Messaging → Messaging Profiles → open your profile:
   - Set **Webhook URL** to
     `https://zgylucxrtlibehptxrzi.supabase.co/functions/v1/sms-webhook`
   - Save.
5. Telnyx portal → Numbers → **+1-214-807-4898** → Messaging Profile →
   choose your profile → Save. (Voice Connection stays E-Caller2.)
6. So inbound SMS finds your account: in the app, Telnyx Setup caller
   number must be `+12148074898`, and that number should also be saved
   in Supabase `telnyx_settings.caller_number` for your user. If it is
   missing, add the secret `SMS_OWNER_USER_ID` with your user id from
   Supabase → Authentication → Users.

### Test SMS

1. Run the app normally: `..\flutter\bin\flutter run -d chrome`
2. Log in (SMS needs a real account, not Guest), open Callbox/Contacts,
   send an SMS to your own mobile with country code. It should say
   "SMS sent" and arrive from +1 214-807-4898.
3. Reply to that SMS from your phone, then refresh the app: the reply
   should appear in Callbox as an incoming message.
4. If sending fails, the message saves as `not_sent`; check Supabase →
   Edge Functions → `send-sms` → Logs for the exact Telnyx error.

SMS cost: a fraction of a cent per US message from the Telnyx balance;
international SMS costs more per message.

## Voicemail (inbound + check by phone)

Uses Telnyx native voicemail on the SIP number — no Call Control or
TeXML app, and the number stays on SIP Connection **E-Caller2**, so
inbound/outbound calling in the app is unchanged. When a call is missed
or declined, Telnyx plays its standard greeting (the greeting cannot be
customised yet), records the caller, and POSTs
`calls.voicemail.completed` to the webhook URL on the SIP connection.
The `voicemail-webhook` Edge Function copies the recording into the
private Supabase Storage bucket `voicemails` (Telnyx recording URLs
expire) and inserts a row in `public.voicemails`; the app shows it in
Callbox with play/pause, a New badge, mark-heard on play, and delete.
Checking voicemail by phone also works: dial `*98` in the app (button in
Callbox) and enter the PIN.

### Setup steps (portal + Supabase, free)

1. Supabase → SQL Editor → run the updated `supabase/schema.sql` again
   (adds the `voicemails` table and the private `voicemails` bucket).
2. Supabase → Edge Functions → deploy `voicemail-webhook` from
   `supabase/functions/voicemail-webhook/index.ts`, with
   **Verify JWT OFF** (Telnyx has no Supabase login). Secrets already
   set for SMS are reused (`TELNYX_PUBLIC_KEY` recommended;
   `TELNYX_API_KEY` optional, only to retry a recording download).
3. Telnyx portal → Numbers → My Numbers → **+1-214-807-4898** → pencil
   icon → **Voice** tab → scroll to **Voice Mail** → toggle ON → set a
   PIN (remember it; needed for *98) → Save.
4. Telnyx portal → SIP Connections → **E-Caller2** → Webhooks → set
   **Webhook URL** to
   `https://zgylucxrtlibehptxrzi.supabase.co/functions/v1/voicemail-webhook`
   → Save. (Other call events also arrive there and are ignored.)
   Note: Telnyx warns a webhook URL makes the connection programmable
   and may anchor media in another region — retest an inbound call
   after setting it; remove the URL if call quality/routing breaks.
5. In the app, Telnyx Setup caller number must be `+12148074898` and
   saved (same as SMS), so the webhook finds your account.

### Test voicemail

1. Update the app, run it, log in (not Guest). First run
   `..\flutter\bin\flutter pub get` once (new `just_audio` package).
2. Call +1 214-807-4898 from your mobile and either decline in the app
   or let it ring out / close the app so nobody answers. Leave a short
   message after the greeting, then hang up.
3. Within about 30 seconds the app should toast "New voicemail from
   ..." with a badge on Callbox. Open Callbox → Voicemail → Play.
   Playing marks it heard; the trash icon deletes it.
4. Also test **Check voicemail (*98)** in Callbox and enter your PIN.
5. If nothing appears: Supabase → Edge Functions → `voicemail-webhook`
   → Logs. "no owner found" means step 5 above; no log at all means
   the webhook URL on E-Caller2 (step 4) or voicemail toggle (step 3).

Voicemail cost: no separate Telnyx voicemail fee found; the deposited
message is an inbound call minute (about $0.0032/min US local inbound
SIP) and recording is about $0.002/min with free storage. A 1-minute
voicemail costs well under one cent from the Telnyx balance.

## Costs to remember

- US number: about $1/month from Telnyx balance.
- US outbound calls: about $0.007/min Telnyx cost (customer price is
  separate, in Plans & Billing).
- Calls to Philippine mobiles: about $0.30+/min — test with US first.

## Add Number (real search + buy in the app)

My Numbers → **Add Number** searches Telnyx inventory (country + optional
area code) and shows real numbers with their monthly price. Tapping
**Buy** asks for confirmation first — buying charges the Telnyx balance
(about $1/month for a US local number, billed monthly until cancelled in
the Telnyx portal). Search itself is free and buys nothing.

The `telnyx-numbers` Edge Function does the Telnyx API work server-side
(the API key never reaches the app): `GET /v2/available_phone_numbers`
for search and `POST /v2/number_orders` for the purchase, with the
order already assigned to SIP Connection **E-Caller2** (found by name,
or set `TELNYX_CONNECTION_ID`) and the messaging profile
(`TELNYX_MESSAGING_PROFILE_ID`), so inbound calls ring in the app and
inbound SMS arrives with no portal steps. The number is saved to
`virtual_numbers` as **Active** (or **Pending** if Telnyx needs
regulatory documents, e.g. some countries — re-check from My Numbers
refresh). It then appears in My Numbers and in the Dialer Call-from list.

**Sync from Telnyx** (My Numbers) imports numbers already owned in
Telnyx, like +1 214-807-4898 bought in the portal, into My Numbers.
It buys nothing.

Notes:
- Voicemail is per-number in Telnyx: a newly bought number has no
  voicemail until Voice Mail is turned ON for it in the portal
  (My Numbers → pencil → Voice tab), same as the first number.
- Philippines numbers may be unavailable or need regulatory documents;
  the app shows Telnyx's real answer instead of pretending.
- To stop paying for a number, delete it in the Telnyx portal
  (Numbers → My Numbers). Deleting in the app alone does not cancel
  Telnyx billing.

### Setup steps (Supabase only, free)

1. Supabase → SQL Editor → run the updated `supabase/schema.sql` again
   (adds `telnyx_order_id` / `monthly_cost` to `virtual_numbers`).
2. Supabase → Edge Functions → deploy `telnyx-numbers` from
   `supabase/functions/telnyx-numbers/index.ts`, with **Verify JWT ON**
   (only signed-in users may search/buy). Secrets `TELNYX_API_KEY` and
   `TELNYX_MESSAGING_PROFILE_ID` are already set for SMS and are reused.

### Test Add Number

1. Update the app, run it, log in (not Guest).
2. My Numbers → **Sync from Telnyx** → +1 214-807-4898 should appear
   as Active. Nothing is charged.
3. My Numbers → **Add Number** → United States, area code 214 →
   **Search numbers** → real numbers with prices appear. Nothing is
   charged yet.
4. Only if you really want a second number: **Buy** → read the confirm
   dialog (price per month, charged to Telnyx balance) → **Buy number**.
   The number appears in My Numbers as Active and in Dialer Call-from;
   call it from your mobile to test ringing, and text it to test SMS.

## Call recording + transcript

Recording is Telnyx native trunking recording, switched on in the
portal in two places (there is no single connection toggle):

- **Incoming:** Telnyx → My Numbers → +1 214-807-4898 → pencil →
  Voice → Services → **Call Recording ON**, format **MP3**, **Single
  Channel** → Save. (Voicemail stays ON too: missed calls still go to
  voicemail, answered calls are recorded.)
- **Outgoing:** Telnyx → Outbound Voice Profiles → the E-Caller
  profile → Advanced Settings → **Record Outbound Calls**: all calls
  (or only ANI +12148074898), MP3, Single Channel → Save.

Trunking recordings do not arrive by webhook, so the app syncs them:
opening **Recordings**, tapping its refresh icon, or ending a
connected call calls the `recordings-sync` Edge Function, which lists
recent recordings via the Telnyx API, keeps only calls to/from your
own numbers (voicemail deposits are skipped), copies the audio into
the private Supabase Storage bucket `recordings` (Telnyx download
URLs expire), and transcribes with Telnyx Speech-to-Text
(`openai/whisper-large-v3-turbo`, multilingual incl. Tagalog) using
the same `TELNYX_API_KEY` - no new account or key. The Recordings
page plays audio, shows the transcript with [mm:ss] timestamps,
searches transcripts, and can retry a failed transcript or delete a
recording. AI summaries are not connected yet and the page says so.
Note: Telnyx `download_urls` are presigned S3 links - the function
must fetch them **without** an Authorization header (S3 rejects
presigned URL + auth header); Bearer is only a fallback. Rows stuck
at `download_failed` are retried automatically on the next sync /
Recordings refresh, and tapping Transcribe re-downloads first.

**Consent:** when recording is on, tell the other person at the start
of the call: "This call may be recorded for quality and training."
Some places require both sides to agree before recording.

### Setup steps

1. Supabase → SQL Editor → run the updated `supabase/schema.sql`
   again (adds `recordings` table + private `recordings` bucket).
2. Supabase → Edge Functions → deploy `recordings-sync` from
   `supabase/functions/recordings-sync/index.ts`, **Verify JWT ON**.
   Secret `TELNYX_API_KEY` is already set and reused.
3. Telnyx portal: turn ON incoming recording on the number and
   outbound recording on the Outbound Voice Profile (above).
4. Update the app (only `lib/main.dart` changed; no `pub get` needed).

### Test recording + transcript

1. Log in (not Guest), call your mobile from the Dialer, talk for
   about 30 seconds, hang up. Say the consent line first.
2. Open **Recordings** (or wait ~25 seconds): the call appears with
   play button; tap play to listen; tap **Transcript** to read it.
3. Call +1 214-807-4898 from your mobile, answer in the app, talk,
   hang up; refresh Recordings - the incoming recording appears too.
4. If nothing appears: check both Telnyx recording toggles are ON and
   saved, then Supabase → Edge Functions → `recordings-sync` → Logs.

Costs: Telnyx recording about **$0.002/min** with free storage, plus
transcription about **$0.0015-$0.005/min** depending on the STT model
(Deepgram Nova-3 via Telnyx is $0.005/min; OpenAI gpt-transcribe
would be $0.0045/min but needs a separate OpenAI key, so Telnyx STT
is used). A 1-minute recorded + transcribed call costs well under
1 cent on top of the call minute itself, from the Telnyx balance.
Recordings stay in Telnyx for 1 year and in Supabase until deleted
in the app.
