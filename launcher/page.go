package main

import (
	"embed"
	"encoding/base64"
	"path"
	"strings"

	"relaylauncher/shared"
)

//go:embed ui.html
var uiHTML string

// The window's logo and the art shown when a build has no news page or
// its pictures can't be downloaded.
//
//go:embed assets/logo.svg assets/art.jpg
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
	read := func(from embed.FS, name string) []byte {
		b, err := from.ReadFile(name)
		if err != nil {
			panic(err) // embedded, so only a build mistake gets here
		}
		return b
	}
	html = strings.ReplaceAll(html, "{{page.js}}", string(read(shared.Files, "page.js")))
	for _, f := range []struct {
		from       embed.FS
		name, mime string
	}{
		{shared.Files, "inter.woff2", "font/woff2"}, {shared.Files, "chakra-petch-bold.woff2", "font/woff2"},
		{assets, "assets/logo.svg", "image/svg+xml"}, {assets, "assets/art.jpg", "image/jpeg"},
	} {
		b := read(f.from, f.name)
		html = strings.ReplaceAll(html, "{{"+path.Base(f.name)+"}}", "data:"+f.mime+";base64,"+base64.StdEncoding.EncodeToString(b))
	}
	return html
}
