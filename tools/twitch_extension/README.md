# The Relay Cards

A Twitch video overlay extension: viewers hover Ryan's items and abilities on the stream and read what they do.

The game (`core/stream_feed.gd`) says where each icon is and what its tooltip says. The Relay Stream app (`tools/stream_app/cards.go`) moves the boxes to where the game sits in the picture and sends them through Twitch while the stream is live. `src/cards.js` waits out the stream's delay and draws them. The text always comes from the game, so a balance patch needs no new version of the extension.

- `test.py` checks it in Chrome with a stand-in for Twitch. `build.py` packs the zip Twitch takes.
- Until Twitch has reviewed a version, only the test accounts listed in the developer console see it.
- The client ID, channel number and secret are entered in the app. Never commit the secret.
