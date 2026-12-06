# Legacy Discord Countdown Bot (Node.js)

Archived original Node.js (`discord.js` v12) implementation of the Discord countdown bot, originally built to count down to Inauguration 2021 and heavily inspired by The Coding Train.

This implementation has been superseded by the Rust bot in [`../discord-countdown-rs/`](../discord-countdown-rs/).

## Files

- `index.js` — Original bot entry point (reads `.env`, `./dates/`, and `./media.txt` from the working directory)
- `package.json` / `package-lock.json` — Node.js dependencies (`discord.js` v12, `dotenv` v8)
- `apache.conf` — Original Apache VirtualHost config (superseded by [`../deploy/nginx-countdown.conf`](../deploy/nginx-countdown.conf))

## Historical Links & Inspiration

- Bot invite URL template: `https://discord.com/oauth2/authorize?client_id=CLIENT_ID&scope=bot`
- [Discord Developer Portal Application](https://discord.com/developers/applications/776452525116883004/information)
- [Coding Train Discord Bot Tutorial](https://youtu.be/7A-bnPlxj4k)
- [discord.js](https://discord.js.org/#/)
