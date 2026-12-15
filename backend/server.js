require('dotenv').config();
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');

const app = express();
const port = Number(process.env.PORT || 3000);
const clientId = process.env.SPOTIFY_CLIENT_ID;
const clientSecret = process.env.SPOTIFY_CLIENT_SECRET;
const jwtSecret = process.env.JWT_SECRET || 'local-development-only-change-this-secret';
const usersFile = path.join(__dirname, 'data', 'users.json');

const allowedOrigins = (process.env.ALLOWED_ORIGINS || '*')
  .split(',').map((origin) => origin.trim()).filter(Boolean);

fs.mkdirSync(path.dirname(usersFile), { recursive: true });
if (!fs.existsSync(usersFile)) fs.writeFileSync(usersFile, '[]', 'utf8');

function readUsers() {
  return JSON.parse(fs.readFileSync(usersFile, 'utf8'));
}
function writeUsers(users) {
  const temporary = usersFile + '.tmp';
  fs.writeFileSync(temporary, JSON.stringify(users, null, 2), { mode: 0o600 });
  fs.renameSync(temporary, usersFile);
}
function createToken(user) {
  return jwt.sign({ sub: user.id, email: user.email }, jwtSecret, { expiresIn: '7d' });
}
function requireAuth(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : '';
  if (!token) return res.status(401).json({ error: 'Please sign in.' });
  try {
    req.auth = jwt.verify(token, jwtSecret);
    return next();
  } catch (_) {
    return res.status(401).json({ error: 'Your session expired. Please sign in again.' });
  }
}

app.disable('x-powered-by');
app.use(helmet());
app.use(cors({
  origin(origin, callback) {
    if (!origin || allowedOrigins.includes('*') || allowedOrigins.includes(origin)) return callback(null, true);
    return callback(null, false);
  },
}));
app.use(express.json({ limit: '16kb' }));
app.use('/api/', rateLimit({ windowMs: 60 * 1000, limit: 60, standardHeaders: 'draft-7', legacyHeaders: false }));

app.get('/health', (_req, res) => res.json({ status: 'ok' }));

// Emoodie accounts are independent of Spotify Developer API access.
app.post('/api/auth/register', async (req, res) => {
  const email = String(req.body.email || '').trim().toLowerCase();
  const password = String(req.body.password || '');
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) return res.status(400).json({ error: 'Enter a valid email address.' });
  if (password.length < 8) return res.status(400).json({ error: 'Password must be at least 8 characters.' });
  try {
    const users = readUsers();
    if (users.some((user) => user.email === email)) return res.status(409).json({ error: 'An account with this email already exists. Please log in.' });
    const user = { id: crypto.randomUUID(), email, passwordHash: await bcrypt.hash(password, 12), createdAt: new Date().toISOString() };
    users.push(user);
    writeUsers(users);
    return res.status(201).json({ token: createToken(user), user: { id: user.id, email: user.email } });
  } catch (error) {
    console.error('Registration failed:', error.message);
    return res.status(500).json({ error: 'Could not create your account. Please try again.' });
  }
});

app.post('/api/auth/login', async (req, res) => {
  const email = String(req.body.email || '').trim().toLowerCase();
  const password = String(req.body.password || '');
  try {
    const user = readUsers().find((entry) => entry.email === email);
    if (!user || !(await bcrypt.compare(password, user.passwordHash))) return res.status(401).json({ error: 'Email or password is incorrect.' });
    return res.json({ token: createToken(user), user: { id: user.id, email: user.email } });
  } catch (error) {
    console.error('Login failed:', error.message);
    return res.status(500).json({ error: 'Could not sign in. Please try again.' });
  }
});

app.get('/api/auth/me', requireAuth, (req, res) => {
  const user = readUsers().find((entry) => entry.id === req.auth.sub);
  if (!user) return res.status(401).json({ error: 'Account not found. Please sign in again.' });
  return res.json({ user: { id: user.id, email: user.email } });
});

// Spotify Web API routes are optional and require an eligible Spotify developer account.
// The Spotify embed player in Flutter Web does not use these endpoints.
let cachedToken = null;
let tokenExpiresAt = 0;
let tokenRequest = null;
async function getSpotifyToken() {
  if (!clientId || !clientSecret) throw Object.assign(new Error('Spotify Web API credentials are not configured.'), { status: 503 });
  if (cachedToken && Date.now() < tokenExpiresAt - 60000) return cachedToken;
  if (tokenRequest) return tokenRequest;
  tokenRequest = (async () => {
    const basic = Buffer.from(clientId + ':' + clientSecret).toString('base64');
    const response = await fetch('https://accounts.spotify.com/api/token', {
      method: 'POST',
      headers: { Authorization: 'Basic ' + basic, 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({ grant_type: 'client_credentials' }),
    });
    if (!response.ok) throw Object.assign(new Error('Spotify Web API authentication failed. Check your developer account access.'), { status: response.status });
    const data = await response.json();
    cachedToken = data.access_token;
    tokenExpiresAt = Date.now() + Number(data.expires_in || 3600) * 1000;
    return cachedToken;
  })();
  try { return await tokenRequest; } finally { tokenRequest = null; }
}
async function spotifyGet(url) {
  const token = await getSpotifyToken();
  const response = await fetch('https://api.spotify.com/v1' + url, { headers: { Authorization: 'Bearer ' + token } });
  const body = await response.json();
  if (!response.ok) throw Object.assign(new Error(body.error?.message || 'Spotify request failed.'), { status: response.status });
  return body;
}

app.get('/api/search', async (req, res) => {
  const query = String(req.query.q || '').trim();
  const type = String(req.query.type || '');
  if (!query) return res.status(400).json({ error: 'Query parameter q is required.' });
  if (!['album', 'artist', 'track'].includes(type)) return res.status(400).json({ error: 'type must be album, artist or track.' });
  if (query.length > 200) return res.status(400).json({ error: 'Search query is too long.' });
  try {
    const url = new URL('https://api.spotify.com/v1/search');
    url.searchParams.set('q', query); url.searchParams.set('type', type); url.searchParams.set('limit', '20');
    const token = await getSpotifyToken();
    const response = await fetch(url, { headers: { Authorization: 'Bearer ' + token } });
    const body = await response.json();
    if (!response.ok) return res.status(response.status).json({ error: body.error?.message || 'Spotify search failed.' });
    return res.json(body);
  } catch (error) {
    console.error('Search request failed:', error.message);
    return res.status(error.status || 502).json({ error: error.message || 'Unable to reach Spotify.' });
  }
});

app.get('/api/albums/:id/tracks', async (req, res) => {
  if (!/^[A-Za-z0-9]+$/.test(req.params.id)) return res.status(400).json({ error: 'Invalid album ID.' });
  try { return res.json(await spotifyGet('/albums/' + encodeURIComponent(req.params.id) + '/tracks?limit=50')); }
  catch (error) { return res.status(error.status || 502).json({ error: error.message }); }
});
app.get('/api/artists/:id', async (req, res) => {
  if (!/^[A-Za-z0-9]+$/.test(req.params.id)) return res.status(400).json({ error: 'Invalid artist ID.' });
  try {
    const id = encodeURIComponent(req.params.id);
    const [artist, albums] = await Promise.all([spotifyGet('/artists/' + id), spotifyGet('/artists/' + id + '/albums?include_groups=album,single&limit=20')]);
    return res.json({ artist, albums: albums.items || [] });
  } catch (error) { return res.status(error.status || 502).json({ error: error.message }); }
});

if (jwtSecret === 'local-development-only-change-this-secret') {
  console.warn('WARNING: using the local JWT_SECRET fallback. Set JWT_SECRET before deployment.');
}
app.listen(port, () => console.log('Emoodie API listening on port ' + port));
