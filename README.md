# WristGPT

WristGPT is a standalone Apple Watch client for ChatGPT-style conversations over Wi-Fi or cellular. Tap its complication, dictate a question, and read the answer on your wrist without carrying an iPhone.

## Features

- Standalone watchOS app
- Cellular and Wi-Fi networking
- WidgetKit complications
- Automatic Watch text input when opened from the complication
- Multi-turn conversations using OpenAI Responses API state
- Server address stored in preferences
- Watch access token stored in Keychain
- No OpenAI API key embedded in the Watch app

## Architecture

The Watch app sends a question to the included Cloudflare Worker. The Worker authenticates the Watch token, calls the OpenAI Responses API, and returns only the answer and response ID.

```text
Apple Watch -> your Cloudflare Worker -> OpenAI Responses API
```

Each person deploying WristGPT pays for their own OpenAI API usage. A ChatGPT subscription cannot be used as API credit.

## Requirements

- Xcode 27 or newer
- Apple Watch running watchOS 27 or newer
- An Apple developer signing team
- A Cloudflare account
- An OpenAI API account and API key

## Build the Watch app

1. Open `WristGPT.xcodeproj` in Xcode.
2. Select the `WristGPT Watch App` target.
3. Choose your development team under Signing & Capabilities.
4. Change bundle identifiers if Xcode reports that they are unavailable.
5. Build and run on a paired physical Apple Watch.
6. Open Settings in WristGPT and enter your Worker URL and Watch token.

The server URL should resemble `https://wristgpt.<your-subdomain>.workers.dev`. Do not add `/api/chat`; the app adds that path automatically.

## Deploy the server

Install Wrangler and authenticate:

```bash
npm install --global wrangler
wrangler login
```

From the `server` directory, create both secrets:

```bash
wrangler secret put OPENAI_API_KEY
wrangler secret put WATCH_TOKEN
```

Use a unique, long random value for `WATCH_TOKEN`. It is a password for your Worker, not an OpenAI tracking ID or API key.

Deploy:

```bash
wrangler deploy
```

Copy the resulting HTTPS address into WristGPT Settings, then enter the same `WATCH_TOKEN` value and tap Save.

For local development, copy `.dev.vars.example` to `.dev.vars`, fill in local values, and run `wrangler dev`. Never commit `.dev.vars`.

## Security

- Never place an OpenAI API key in Swift source, an asset catalog, or the app bundle.
- Keep `OPENAI_API_KEY`, `WATCH_TOKEN`, `.dev.vars`, and `.env` files out of Git.
- Deploy a separate Worker and Watch token for each person unless you intentionally want to pay for their requests.
- Before publishing to the App Store, add rate limiting, abuse protection, privacy disclosures, and a user-facing setup flow.

## OpenAI model

The Worker defaults to `gpt-5.6-terra` with low reasoning effort for a balance of response quality, latency, and cost on a Watch. Change `OPENAI_MODEL` in `server/wrangler.toml` if another available model better suits your account and workload.

## License

MIT
