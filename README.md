# Ringable

Ringable is a native SwiftUI iPhone app for creating a phone-number account, adding friends by phone number, seeing who is available, and calling available friends through the Phone app.

## What it does

- Create an account with your name and phone number. No phone verification is required.
- Store profiles and friendships in Supabase.
- Add a friend by phone number.
- Set your own profile status to available or unavailable.
- Pull each friend's availability from their Supabase profile.
- Tap the phone button to call an available friend with `tel://`.
- Persist only the current local account ID on-device with `UserDefaults`.

## Supabase setup

Create these tables in Supabase:

```sql
create table public.profiles (
  id uuid not null,
  is_available boolean not null default true,
  created_at timestamp with time zone not null default now(),
  name text null,
  phone text null,
  constraint profiles_pkey primary key (id)
);

create table public.friends (
  id uuid not null default gen_random_uuid (),
  created_at timestamp with time zone not null default now(),
  friend_a_id uuid null,
  friend_b_id uuid null,
  constraint friends_pkey primary key (id)
);
```

Then open `Ringable/SupabaseConfig.swift` and set:

```swift
static let projectURL = "https://YOUR-PROJECT.supabase.co"
static let anonKey = "YOUR_SUPABASE_ANON_KEY"
```

For quick testing, make sure your Supabase Row Level Security policies allow the anon key to select, insert, update, and delete the rows this app needs. For production, replace the local UUID account approach with real Supabase Auth and stricter policies.

## Run it

Open `Ringable.xcodeproj` in Xcode, select an iPhone simulator or device, and run the `Ringable` scheme.

Phone calls only launch on a real iPhone. The iOS Simulator may ignore or reject `tel://` links.
