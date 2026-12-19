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

## SMS (after voice works)

SMS sending needs a backend because the Telnyx API key must never be in
the app. Next build step: a Supabase Edge Function named `send-sms` that
holds the Telnyx API key as a Supabase secret and sends via the Telnyx
Messaging API using your messaging profile. The app already calls it;
it activates when built with `--dart-define=TELNYX_SMS_BACKEND_READY=true`.
Until then, messages are saved as `not_sent` and the app says so.

## Costs to remember

- US number: about $1/month from Telnyx balance.
- US outbound calls: about $0.007/min Telnyx cost (customer price is
  separate, in Plans & Billing).
- Calls to Philippine mobiles: about $0.30+/min — test with US first.
