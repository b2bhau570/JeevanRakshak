# JeevanRakshak AI Proxy

This service exposes a simple `POST /chat` endpoint for the Flutter app. It keeps the Sarvam API key on the server instead of shipping it inside the mobile application.

## Local run

1. Copy `.env.example` to `.env`.
2. Install dependencies:

```bash
npm install
```

3. Set environment variables:

```env
SARVAM_API_KEY=your_real_key
SARVAM_MODEL=sarvam-m
SARVAM_API_URL=https://api.sarvam.ai/v1/chat/completions
```

4. Start the server:

```bash
npm start
```

5. Verify health:

```bash
curl http://localhost:10000/health
```

6. Test chat:

```bash
curl -X POST http://localhost:10000/chat ^
  -H "Content-Type: application/json" ^
  -d "{\"message\":\"Summarize these vitals safely.\"}"
```

## Render

- Runtime: Node
- Root directory: `backend`
- Build command: `npm install`
- Start command: `npm start`
- Environment variables:
  - `SARVAM_API_KEY=your_key`
  - `SARVAM_MODEL=sarvam-m`
  - `SARVAM_API_URL=https://api.sarvam.ai/v1/chat/completions`

Render does not automatically read your local `backend/.env` file from the repo at runtime. Add the variables manually in the Render Dashboard under `Environment`, or use `Add from .env` to upload them once into Render.

## Notes

- If `SARVAM_MODEL` is missing, the backend defaults to `sarvam-m`.
- If the configured model fails because it is unavailable or invalid, the backend retries with `sarvam-30b`.
- The backend always returns a `reply` field for upstream AI failures so the Flutter app does not crash on model errors.
