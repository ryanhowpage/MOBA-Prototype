package main

import (
	"io"
	"net/http"
	"strings"
	"testing"
	"time"
)

type capture struct{ auth string }

func (c *capture) RoundTrip(r *http.Request) (*http.Response, error) {
	c.auth = r.Header.Get("Authorization")
	return &http.Response{StatusCode: 200, Body: io.NopCloser(strings.NewReader("")), Request: r}, nil
}

// The expected signature was computed by botocore's S3SigV4Auth for the same
// request (and matches tools/launcher_publish.py).
func TestSignatureMatchesBotocore(t *testing.T) {
	cap := &capture{}
	httpClient = &http.Client{Transport: cap}
	c := config{"https://ewr1.vultrobjects.com", "relay-updates", "AKIDEXAMPLE", "wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY", "us-east-1", ""}
	_, _, err := c.request("PUT", "channels/beta/manifest.json", []byte(`{"hello": "world"}`), "",
		map[string]string{"content-type": "application/json", "x-amz-acl": "public-read", "cache-control": "no-cache, max-age=0"},
		time.Date(2026, 11, 30, 19, 0, 0, 0, time.UTC))
	if err != nil {
		t.Fatal(err)
	}
	want := "Signature=9e1366a80307b2d4835614f64fa35763ff27fada2cf80837b6890404801dab1c"
	if !strings.HasSuffix(cap.auth, want) {
		t.Fatalf("got %s", cap.auth)
	}
}
