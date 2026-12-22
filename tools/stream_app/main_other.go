//go:build !windows

package main

import (
	"fmt"
	"log"
	"net/http"
	"os"
)

func main() {
	host := fmt.Sprintf("127.0.0.1:%d", appPort)
	e := newEngine(os.Args[1], "http://"+host)
	if _, err := listenFeed(e.onPacket); err != nil {
		log.Fatal(err)
	}
	go e.run()
	go e.runCards(cardsURL)
	log.Fatal(http.ListenAndServe(host, e.handler(host)))
}
