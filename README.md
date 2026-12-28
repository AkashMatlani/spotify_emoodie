# Emoodie

Emoodie is a small music discovery app I'm building with Flutter. The idea is simple: pick a mood, find something to listen to, and use Spotify for the music.

The app has its own email and password sign-in, a Home screen with mood playlists and featured music, Search, Library and Profile screens. It also lets you link a Spotify account.

## What you can do

- Create an Emoodie account or sign in with an existing one.
- Link a Spotify account using Spotify's sign-in page.
- Pick from Happy, Sad, Chill, Focus and Workout playlists.
- Browse a few featured Spotify picks, including *Blinding Lights* and *After Hours* by The Weeknd.
- Search for tracks, albums and artists.
- Open Spotify playlists and featured items from the app.
- Use the Spotify playlist embed on the web version.
- On Android, open Spotify to continue listening.

A quick note about playback: Emoodie doesn't provide its own Spotify streaming service. Spotify controls playback, skips and track availability. Some playback features require Spotify Premium.


## App screenshots

A look at the main Emoodie screens.

<table>
  <tr>
    <td align="center" width="50%">
      <img src="assets/screenshots/HomeScreen.png" alt="Emoodie Home screen" width="100%" />
      <br /><strong>Home</strong>
      <br /><sub>Explore music by mood and find featured picks.</sub>
    </td>
    <td align="center" width="50%">
      <img src="assets/screenshots/SearchScreen.png" alt="Emoodie Search screen" width="100%" />
      <br /><strong>Search</strong>
      <br /><sub>Look for tracks, albums and artists.</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="assets/screenshots/DiscoverMusicScreen.png" alt="Emoodie Discover Music screen" width="100%" />
      <br /><strong>Discover Music</strong>
      <br /><sub>Browse curated music and recommendations.</sub>
    </td>
    <td align="center" width="50%">
      <img src="assets/screenshots/LibraryScreen.png" alt="Emoodie Library screen" width="100%" />
      <br /><strong>Library</strong>
      <br /><sub>Visit your music library.</sub>
    </td>
  </tr>
  <tr>
    <td align="center" colspan="2">
      <img src="assets/screenshots/ProfileScreen.png" alt="Emoodie Profile screen" width="50%" />
      <br /><strong>Profile</strong>
      <br /><sub>View your Emoodie account and Spotify connection.</sub>
    </td>
  </tr>
</table>

## Built with

- Flutter and Dart
- flutter_bloc for state management
- Dio for HTTP requests
- Node.js and Express for the backend
- Spotify OAuth for account connection
- audioplayers for short audio previews where a preview is available
- url_launcher and app_links for opening Spotify and handling app links

## Running it locally

You'll need Flutter, Dart and Node.js 18 or newer installed.

### 1. Get the code

```powershell
git clone https://github.com/AkashMatlani/spotify_emoodie.git
cd spotify_emoodie
```

### 2. Set up the backend

The backend handles Emoodie sign-in and the Spotify OAuth callback. From the project folder:

```powershell
cd backend
Copy-Item .env.example .env
npm install
```

Open `backend/.env` and fill in the values:

```env
SPOTIFY_CLIENT_ID=your_spotify_client_id
SPOTIFY_CLIENT_SECRET=your_spotify_client_secret
SPOTIFY_REDIRECT_URI=http://127.0.0.1:3000/api/spotify/callback
EMOODIE_WEB_URL=http://127.0.0.1:7357/
JWT_SECRET=replace_with_a_long_random_secret
```

Keep the Spotify Client Secret and JWT secret on the backend. Don't put either one in Flutter code or commit your real `.env` file.

Start the backend:

```powershell
npm start
```

You can check that it is responding at [http://localhost:3000/health](http://localhost:3000/health).

### 3. Run the Flutter app

Open another terminal in the project root:

```powershell
flutter pub get
flutter run -d chrome --web-hostname=127.0.0.1 --web-port=7357 --dart-define=API_BASE_URL=http://localhost:3000
```

For an Android emulator, use the emulator's host address for the backend:

```powershell
flutter run -d <device-id> --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

A physical Android phone needs to use your computer's LAN IP address instead of `10.0.2.2`.

## Spotify setup

Create an app in the [Spotify Developer Dashboard](https://developer.spotify.com/dashboard) and add the redirect URI you're using to its settings.

For local web development, the callback is:

```
http://127.0.0.1:3000/api/spotify/callback
```

For Android, the app uses the `emoodie://spotify-callback` deep link. Spotify requires a redirect URI that is registered in the Developer Dashboard; for local Android testing this usually means exposing your backend through an HTTPS development tunnel and registering that HTTPS callback. Set `SPOTIFY_REDIRECT_URI` to match it.

If you're deploying the app, use your real HTTPS backend and frontend URLs and register the production callback with Spotify.

## A few things worth knowing

Spotify API access depends on the developer account and Spotify's current app access rules. If the API returns a 403 because the app owner doesn't meet Spotify's access requirements, live catalogue search won't work until Spotify grants access. The curated playlist and featured links are included so there's still something to explore.

Spotify's Web Playback SDK requires Premium for the listener. The web app uses Spotify's official embeds, while Android opens Spotify for full playback. Short previews may be available for some tracks, but Spotify doesn't provide a preview for every track.

Emoodie's local development accounts are stored in `backend/data/users.json` (this file should stay out of Git). Passwords are hashed and sessions use JWTs. For a production release, the local JSON store should be replaced with a proper database, and the backend should use HTTPS, a strong secret and appropriately restricted CORS settings.

## Tests

Run the Flutter tests with:

```powershell
flutter test --no-pub
```

## Project status

This is a work in progress. I'm still improving the screens, Spotify integration and the build pipeline, so some features and behaviours may change as the project develops.

---

Emoodie is an independent project and isn't affiliated with, endorsed by or sponsored by Spotify. Spotify and its logos are trademarks of Spotify AB.
