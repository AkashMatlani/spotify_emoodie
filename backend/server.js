require('dotenv').config();
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');

const app = express();
const port = Number(process.env.PORT || 3000);
const clientId = process.env.SPOTIFY_CLIENT_ID;
const clientSecret = process.env.SPOTIFY_CLIENT_SECRET;

if (!clientId || !clientSecret) {
  console.error('Missing SPOTIFY_CLIENT_ID or SPOTIFY_CLIENT_SECRET.');
  process.exit(1);
}

const allowedOrigins = (process.env.ALLOWED_ORIGINS || '*')
  .split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);

app.disable('x-powered-by');
app.use(helmet());
app.use(cors({
  origin(origin, callback) {
    // Requests from native apps and command-line health checks have no Origin.
    if (!origin || allowedOrigins.includes('*') || allowedOrigins.includes(origin)) {
      return callback(null, true);
    }
    return callback(null, false);
  },
}));
app.use(express.json({ limit: '16kb' }));
app.use('/api/', rateLimit({
  windowMs: 60 * 1000,
  limit: 60,
  standardHeaders: 'draft-7',
  legacyHeaders: false,
}));

let cachedToken = null;
let tokenExpiresAt = 0;
let tokenRequest = null;

async function getSpotifyToken() {
  if (cachedToken && Date.now() < tokenExpiresAt - 60_000) {
    return cachedToken;
  }
  if (tokenRequest) return tokenRequest;

  tokenRequest = (async () => {
    const basic = Buffer.from(clientId + ':' + clientSecret).toString('base64');
    const response = await fetch('https://accounts.spotify.com/api/token', {
      method: 'POST',
      headers: {
        Authorization: 'Basic ' + basic,
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: new URLSearchParams({ grant_type: 'client_credentials' }),
    });
    if (!response.ok) {
      throw new Error('Spotify authentication failed with status ' + response.status);
    }
    const data = await response.json();
    cachedToken = data.access_token;
    tokenExpiresAt = Date.now() + Number(data.expires_in || 3600) * 1000;
    return cachedToken;
  })();

  try {
    return await tokenRequest;
  } finally {
    tokenRequest = null;
  }
}

app.get('/health', (_req, res) => res.json({ status: 'ok' }));

app.get('/api/search', async (req, res) => {
  const query = String(req.query.q || '').trim();
  const type = String(req.query.type || '');
  if (!query) return res.status(400).json({ error: 'Query parameter q is required.' });
  if (!['album', 'artist', 'track'].includes(type)) {
    return res.status(400).json({ error: 'type must be album, artist or track.' });
  }
  if (query.length > 200) {
    return res.status(400).json({ error: 'Search query is too long.' });
  }

  try {
    const token = await getSpotifyToken();
    const spotifyUrl = new URL('https://api.spotify.com/v1/search');
    spotifyUrl.searchParams.set('q', query);
    spotifyUrl.searchParams.set('type', type);
    spotifyUrl.searchParams.set('limit', '20');

    const spotifyResponse = await fetch(spotifyUrl, {
      headers: { Authorization: 'Bearer ' + token },
    });
    const body = await spotifyResponse.json();
    if (!spotifyResponse.ok) {
      return res.status(spotifyResponse.status).json({
        error: body.error?.message || 'Spotify search failed.',
      });
    }
    return res.json(body);
  } catch (error) {
    console.error('Search request failed:', error.message);
    return res.status(502).json({ error: 'Unable to reach Spotify. Please try again.' });
  }
});


async function spotifyGet(path) {
  const token = await getSpotifyToken();
  const response = await fetch('https://api.spotify.com/v1' + path, {
    headers: { Authorization: 'Bearer ' + token },
  });
  const body = await response.json();
  if (!response.ok) {
    const error = new Error(body.error?.message || 'Spotify request failed.');
    error.status = response.status;
    throw error;
  }
  return body;
}

app.get('/api/albums/:id/tracks', async (req, res) => {
  if (!/^[A-Za-z0-9]+$/.test(req.params.id)) {
    return res.status(400).json({ error: 'Invalid album ID.' });
  }
  try {
    const data = await spotifyGet('/albums/' + encodeURIComponent(req.params.id) + '/tracks?limit=50');
    return res.json(data);
  } catch (error) {
    console.error('Album detail request failed:', error.message);
    return res.status(error.status || 502).json({ error: error.message || 'Unable to load album tracks.' });
  }
});

app.get('/api/artists/:id', async (req, res) => {
  if (!/^[A-Za-z0-9]+$/.test(req.params.id)) {
    return res.status(400).json({ error: 'Invalid artist ID.' });
  }
  try {
    const id = encodeURIComponent(req.params.id);
    const [artist, albums] = await Promise.all([
      spotifyGet('/artists/' + id),
      spotifyGet('/artists/' + id + '/albums?include_groups=album,single&limit=20'),
    ]);
    return res.json({ artist, albums: albums.items || [] });
  } catch (error) {
    console.error('Artist detail request failed:', error.message);
    return res.status(error.status || 502).json({ error: error.message || 'Unable to load artist details.' });
  }
});

app.listen(port, () => {
  console.log('Spotify eMoodie API listening on port ' + port);
});
