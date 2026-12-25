package main

import (
	"embed"
	"encoding/base64"
	"strings"
)

//go:embed ui.html
var uiHTML string

// The window's fonts, logo and the art shown when a build has no news page or
// its pictures can't be downloaded. Fonts are Latin subsets of art/fonts.
//
//go:embed assets/*.woff2 assets/logo.svg assets/art.jpg
var assets embed.FS

// links are the only web pages the window can open, by name.
var links = map[string]string{
	"website": "https://relaymoba.com/",
	"discord": "https://discord.gg/hCCgKKyq9p",
	"privacy": "https://relaymoba.com/privacy/",
}

// pageHTML is ui.html with its assets written in as data: addresses, because
// the page is handed to WebView2 as one string (which must stay under 2 MB).
func pageHTML() string {
	html := uiHTML
	for _, f := range []struct{ name, mime string }{
		{"inter.woff2", "font/woff2"}, {"chakra-petch-bold.woff2", "font/woff2"},
		{"logo.svg", "image/svg+xml"}, {"art.jpg", "image/jpeg"},
	} {
		b, err := assets.ReadFile("assets/" + f.name)
		if err != nil {
			panic(err) // embedded, so only a build mistake gets here
		}
		html = strings.ReplaceAll(html, "{{"+f.name+"}}", "data:"+f.mime+";base64,"+base64.StdEncoding.EncodeToString(b))
	}
	return html
}
