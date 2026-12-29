// Package shared holds what the launcher's page and the Spectator's page
// (stream/ui.html) both use: the fonts, which are Latin subsets of art/fonts,
// and page.js for the game's files, news, account and crash question.
package shared

import "embed"

//go:embed *.woff2 page.js
var Files embed.FS
