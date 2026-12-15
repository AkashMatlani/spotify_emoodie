# Emoodie

Flutter music discovery app with Emoodie email/password accounts and Spotify account connection.

## What works

- Create an Emoodie account and log in with email and password.
- Connect Spotify from the signed-in home page using Spotify's official OAuth sign-in.
- Spotify returns users to Emoodie after approval (web callback or Android app deep link).
- After a successful connection, Emoodie opens the Happy / Mood Booster playlist automatically.
- Choose Happy, Sad, Chill, Focus or Workout playlists.
- On Flutter Web, Spotify's official embedded playlist player is displayed in Emoodie.
- On Android, the selected playlist opens in the Spotify app.
- Emoodie never asks for or stores a Spotify password. The Spotify Client Secret stays on the backend.

## Spotify setup (required for Spotify sign-in)

1. Open your app in the [Spotify Developer Dashboard](https://developer.spotify.com/dashboard).
2. In Settings, add this exact local Redirect URI:
   `http://127.0.0.1:3000/api/spotify/callback`
3. Copy your Spotify Client ID and Client Secret into `backend/.env`. Never put the Client Secret in Flutter code or commit it to GitHub.
4. Copy `backend/.env.example` to `backend/.env` and set:
   - `SPOTIFY_CLIENT_ID`
   - `SPOTIFY_CLIENT_SECRET`
   - `SPOTIFY_REDIRECT_URI=http://127.0.0.1:3000/api/spotify/callback`
   - `EMOODIE_WEB_URL=http://127.0.0.1:7357/`
   - a strong random `JWT_SECRET`

For a deployed app, register the HTTPS callback URL in Spotify Dashboard and set `SPOTIFY_REDIRECT_URI` and `EMOODIE_WEB_URL` to the deployed URLs.

## Start the backend (Windows PowerShell)

Requirements: Node.js 18 or newer.

```powershell
cd D:\spotify_eMoodie\backend
Copy-Item .env.example .env
# Edit .env and add the Spotify Client ID and Client Secret
npm install
npm start
```

Check the API at `http://localhost:3000/health`.

## Run Flutter Web

Open a second PowerShell window:

```powershell
cd D:\spotify_eMoodie
flutter pub get
flutter run -d chrome --web-hostname=127.0.0.1 --web-port=7357 --dart-define=API_BASE_URL=http://localhost:3000
```

## Run Android

For an Android emulator:

```powershell
cd D:\spotify_eMoodie
flutter pub get
flutter run -d <device-id> --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

The Android OAuth callback uses the `emoodie://spotify-callback` deep link registered in AndroidManifest.xml. For local Android testing, expose your backend through an HTTPS tunnel (for example, a temporary development tunnel), register that HTTPS callback URL in Spotify Dashboard, and set `SPOTIFY_REDIRECT_URI` to it. Set `API_BASE_URL` to the backend address reachable by the Android device (the emulator normally uses `http://10.0.2.2:3000`). A physical Android device must use your computer's LAN IP for `API_BASE_URL`.

## Spotify playback limits

Spotify sign-in does not grant full-track playback by itself. Spotify's Web Playback SDK requires Premium. Spotify may also limit API access for developer apps based on the developer account's tier. Emoodie therefore uses Spotify's official playlist embed on Web and opens Spotify playlists on Android. If Spotify refuses authorization or playback, Emoodie shows a message and the mood playlist choices remain available. Playback, skips and full-track availability are controlled by Spotify and the listener's account.

## Emoodie account storage

Passwords are hashed with bcrypt and sessions use signed JWTs. Local development accounts are stored in `backend/data/users.json` (ignored by Git). Before production, use a managed database, HTTPS, a strong JWT secret and restrictive CORS origins.
