# Emoodie

Flutter music discovery app with Emoodie email/password accounts and Spotify's official playlist embeds.

## What works without Spotify Web API access

- Create an Emoodie account and log in with email and password.
- Passwords are hashed with bcrypt on the Node API; sessions use signed JWTs.
- The API stores local development accounts in `backend/data/users.json` (ignored by Git).
- Choose a mood: Happy, Sad, Chill, Focus or Workout.
- On Flutter Web, mood selections load Spotify's official playlist embed.
- On Android/iOS, mood selections open the matching playlist in the Spotify app.
- Spotify handles its own sign-in and playback controls. Emoodie never asks for a Spotify password.

## Spotify API limitation

Live Spotify catalogue search and album/artist details still use the Spotify Web API. Spotify's Personal developer tier requires the app owner to have Premium and limits access to the owner plus up to five authorised users. If the developer account is blocked, the mood playlists remain available but live catalogue search does not. Spotify embeds do not bypass Spotify Free playback or skip limits.

## 1. Start the backend (Windows PowerShell)

Requirements: Node.js 18 or newer.

```powershell
cd D:\spotify_eMoodie\backend
npm install
npm start
```

The API listens on `http://localhost:3000`. Check `http://localhost:3000/health`.

For local development, the API creates `backend/data/users.json` automatically. Before deploying, set a strong random `JWT_SECRET` environment variable and use a managed database rather than the local JSON file.

## 2. Start Flutter Web (Windows PowerShell)

Open a second PowerShell window:

```powershell
cd D:\spotify_eMoodie
flutter pub get
flutter run -d chrome --web-hostname=127.0.0.1 --web-port=7357 --dart-define=API_BASE_URL=http://localhost:3000
```

No Spotify Client ID or Client Secret is required to sign up, log in, or play the mood playlist embeds.

## 3. Android

For the Android emulator, use the host machine address:

```powershell
flutter run -d <device-id> --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

For a physical Android device, use your computer's LAN IP address. Use HTTPS for release builds and production.

## 4. Deploy

A Render Blueprint is provided in `render.yaml`. Configure `JWT_SECRET` and `ALLOWED_ORIGINS` in the hosting dashboard. Only configure Spotify Web API credentials if your Spotify developer account has the required access.

Build Flutter Web using your deployed API URL:

```powershell
flutter build web --release --dart-define=API_BASE_URL=https://YOUR-API-HOST
```

## Notes

- The existing search UI remains in place for accounts with Spotify Web API access. When Spotify blocks API access, Emoodie displays a message directing users to the mood playlists.
- On Web, Spotify embeds provide playback within Emoodie. Spotify may ask the listener to sign in, and playback/skip options are controlled by Spotify and the listener's account.
- On Android/iOS, Emoodie opens the playlist in Spotify; it does not stream full Spotify tracks inside its own native audio player.
