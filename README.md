# Spotify eMoodie

A Flutter music discovery app for tracks, albums and artists, with Spotify playback embeds on Web. The existing Material UI,
grid/list presentation, and BLoC/Cubit state management are retained.

## Architecture

- Emoodie email/password signup and login work independently of Spotify. Passwords are bcrypt-hashed and users are stored in `backend/data/users.json` for local development.
- The home screen includes verified Spotify mood playlists (Happy, Sad, Chill, Focus and Workout) using Spotify's official playlist embeds. Spotify login happens within Spotify's own player when requested; Emoodie does not collect Spotify passwords.



- Flutter (web, Android, iOS) -> this project's small Node API -> Spotify Web API.
- Spotify Client ID and Client Secret are stored only by the API server.
- The Flutter app receives track, album and artist search results through `/api/search`; it does not
  request or store Spotify access tokens.

## 1. Run the API locally

Requirements: Node.js 18 or newer.

```bash
cd backend
cp .env.example .env
```

Set `SPOTIFY_CLIENT_ID` and `SPOTIFY_CLIENT_SECRET` in `backend/.env`
using credentials from your Spotify developer dashboard.

```bash
npm install
npm start
```

The API creates `backend/data/users.json` on first startup for local development. Do not commit this file; for production, use a managed database and configure a strong `JWT_SECRET`. The API listens on `http://localhost:3000`. Check
`http://localhost:3000/health`.

## 2. Run Flutter

From the repository root:

```bash
flutter pub get
flutter devices
```

Web (Chrome):

```bash
flutter run -d chrome --web-hostname=127.0.0.1 --web-port=7357 --dart-define=API_BASE_URL=http://localhost:3000
```

Android emulator (the Android emulator reaches the host machine via 10.0.2.2):

```bash
flutter run -d <device-id> --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

iOS simulator: use a deployed HTTPS API URL (or an HTTPS development tunnel).
iOS App Transport Security blocks plain HTTP by default.

```bash
flutter run -d <device-id> --dart-define=API_BASE_URL=https://YOUR-API-HOST
```

For a physical Android device, use your computer's LAN IP address instead of
`localhost` for a debug build. The Android debug manifest permits local HTTP
for development only. Use HTTPS for release builds and for iOS.

## 3. Build Flutter Web

Use the publicly reachable HTTPS URL of your deployed API:

```bash
flutter build web --release --dart-define=API_BASE_URL=https://YOUR-API-HOST
```

The output is in `build/web/`.

## 4. Deploy the API

A Render Blueprint is provided in `render.yaml`. Create the service from that
file and set the `SPOTIFY_CLIENT_ID`, `SPOTIFY_CLIENT_SECRET`, and
`ALLOWED_ORIGINS` environment variables in the hosting dashboard.
`ALLOWED_ORIGINS` is a comma-separated list of trusted web origins, e.g.
`https://your-app.example.com`. Native mobile requests do not send a browser
Origin header.

Then use the deployed API URL in the Flutter `--dart-define` command above.
Do not put Spotify credentials in Flutter assets, `.env` files, or
`--dart-define` values.

## Notes

- Browser connectivity is treated as an advisory online/offline signal. An
  online network does not guarantee Spotify or the API is reachable; request
  errors are still handled by the existing SearchBloc.
- Spotify Client Credentials authentication is performed server-side and
  access tokens are cached until shortly before expiry.
- The search field and album/artist/track views are retained for eligible Spotify Web API accounts. The current Spotify Personal developer tier requires the app owner to have Premium and permits only the owner plus up to five authorised users. If API access is blocked, use the mood playlists above.
- On Flutter Web, selecting a mood loads Spotify's official playlist Embed in the player area. On Android/iOS, mood selections open the matching playlist in Spotify. Spotify controls playback; Free users may have account-specific listening and skip restrictions. The embed does not bypass Spotify Free restrictions.
- On Android and iOS, the existing in-app player plays a short preview only when Spotify supplies a `preview_url`; preview availability is not guaranteed. Users can open the full track in Spotify.
- The Web Playback SDK is not used because Spotify requires Premium for it. The Web app uses Spotify Embeds instead.
