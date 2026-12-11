package main

import (
	"crypto"
	"crypto/rand"
	"crypto/rsa"
	"crypto/sha256"
	"crypto/x509"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"encoding/pem"
	"errors"
	"golang.org/x/crypto/nacl/box"
	"os"
	"path/filepath"
	"strings"
)

var raw64 = base64.RawURLEncoding

func randomToken(n int) string { b := make([]byte, n); rand.Read(b); return raw64.EncodeToString(b) }
func digest(s string) string   { sum := sha256.Sum256([]byte(s)); return hex.EncodeToString(sum[:]) }
func publicDER(key *rsa.PrivateKey) []byte {
	b, err := x509.MarshalPKIXPublicKey(&key.PublicKey)
	if err != nil {
		panic(err)
	}
	return b
}
func kid(key *rsa.PrivateKey) string { return digest(string(publicDER(key)))[:16] }
func atomicFile(path string, data []byte) error {
	f, e := os.CreateTemp(filepath.Dir(path), ".new-")
	if e != nil {
		return e
	}
	defer os.Remove(f.Name())
	if _, e = f.Write(data); e == nil {
		e = f.Sync()
	}
	closeErr := f.Close()
	if e != nil {
		return e
	}
	if closeErr != nil {
		return closeErr
	}
	return os.Rename(f.Name(), path)
}
func rotate(dir string) error {
	key, e := rsa.GenerateKey(rand.Reader, 2048)
	if e != nil {
		return e
	}
	id := kid(key)
	if e = atomicFile(filepath.Join(dir, "signing-"+id+".pem"), pem.EncodeToMemory(&pem.Block{Type: "RSA PRIVATE KEY", Bytes: x509.MarshalPKCS1PrivateKey(key)})); e != nil {
		return e
	}
	return atomicFile(filepath.Join(dir, "active-kid"), []byte(id))
}

type keys struct {
	active          string
	signing         *rsa.PrivateKey
	public          map[string]*rsa.PublicKey
	boxPub, boxPriv [32]byte
}

func loadKeys(dir string) (keys, error) {
	var k keys
	k.public = map[string]*rsa.PublicKey{}
	path := filepath.Join(dir, "active-kid")
	id, e := os.ReadFile(path)
	if os.IsNotExist(e) {
		if e = rotate(dir); e != nil {
			return k, e
		}
		id, e = os.ReadFile(path)
	}
	if e != nil {
		return k, e
	}
	k.active = string(id)
	files, e := filepath.Glob(filepath.Join(dir, "signing-*.pem"))
	if e != nil {
		return k, e
	}
	for _, f := range files {
		b, e := os.ReadFile(f)
		if e != nil {
			return k, e
		}
		block, _ := pem.Decode(b)
		if block == nil {
			return k, errors.New("invalid signing key")
		}
		key, e := x509.ParsePKCS1PrivateKey(block.Bytes)
		if e != nil {
			return k, e
		}
		id := kid(key)
		k.public[id] = &key.PublicKey
		if id == k.active {
			k.signing = key
		}
	}
	if k.signing == nil {
		return k, errors.New("active signing key missing")
	}
	path = filepath.Join(dir, "box.key")
	b, e := os.ReadFile(path)
	if os.IsNotExist(e) {
		pub, priv, e := box.GenerateKey(rand.Reader)
		if e != nil {
			return k, e
		}
		b = append(append([]byte{}, pub[:]...), priv[:]...)
		if e = atomicFile(path, b); e != nil {
			return k, e
		}
	} else if e != nil {
		return k, e
	}
	if len(b) != 64 {
		return k, errors.New("invalid box key")
	}
	copy(k.boxPub[:], b[:32])
	copy(k.boxPriv[:], b[32:])
	return k, nil
}

type claims struct {
	Dev  bool   `json:"dev"`
	Iss  string `json:"iss"`
	Sub  string `json:"sub"`
	Name string `json:"name"`
	Did  string `json:"did"`
	Iat  int64  `json:"iat"`
	Exp  int64  `json:"exp"`
	Ver  int    `json:"ver"`
}

func part(v any) string {
	b, e := json.Marshal(v)
	if e != nil {
		panic(e)
	}
	return raw64.EncodeToString(b)
}
func (k keys) sign(c any) (string, error) {
	s := part(map[string]string{"alg": "RS256", "typ": "JWT", "kid": k.active}) + "." + part(c)
	sum := sha256.Sum256([]byte(s))
	sig, e := rsa.SignPKCS1v15(rand.Reader, k.signing, crypto.SHA256, sum[:])
	return s + "." + raw64.EncodeToString(sig), e
}
func (k keys) verify(s string, now int64) (claims, bool) {
	c, ok := k.verifyType(s, now, "")
	return c.claims, ok
}

// Session tokens have no payload type. A join ticket cannot authorize account requests.
func (k keys) verifyType(s string, now int64, typ string) (ticketClaims, bool) {
	var c ticketClaims
	p := strings.Split(s, ".")
	if len(p) != 3 {
		return c, false
	}
	h, e := raw64.DecodeString(p[0])
	var header struct{ Alg, Kid string }
	if e != nil || json.Unmarshal(h, &header) != nil || header.Alg != "RS256" {
		return c, false
	}
	pk := k.public[header.Kid]
	sig, e := raw64.DecodeString(p[2])
	if pk == nil || e != nil {
		return c, false
	}
	sum := sha256.Sum256([]byte(p[0] + "." + p[1]))
	if rsa.VerifyPKCS1v15(pk, crypto.SHA256, sum[:], sig) != nil {
		return c, false
	}
	b, e := raw64.DecodeString(p[1])
	if e != nil || json.Unmarshal(b, &c) != nil {
		return c, false
	}
	return c, c.Typ == typ && c.Iss == "relay-accounts" && c.Ver == 1 && c.Sub != "" && c.Exp > now && c.Iat <= now+60
}
