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

## Costs to remember

- US number: about $1/month from Telnyx balance.
- US outbound calls: about $0.007/min Telnyx cost (customer price is
  separate, in Plans & Billing).
- Calls to Philippine mobiles: about $0.30+/min — test with US first.
