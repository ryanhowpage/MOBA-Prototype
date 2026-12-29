package instance

import "testing"

func TestInstanceRestart(t *testing.T) {
	key := Key("test", t.TempDir())
	release, err := Claim(key, 0)
	if err != nil || release == nil {
		t.Fatal("first start", err)
	}
	blocked := make(chan bool)
	restarted := make(chan bool)
	go func() {
		duplicate, err := Claim(key, 20)
		if duplicate != nil {
			duplicate()
		}
		blocked <- duplicate == nil && err == nil
		next, err := Claim(key, 3000)
		if next != nil {
			next()
		}
		restarted <- next != nil && err == nil
	}()
	ok := <-blocked
	release()
	if !<-restarted || !ok {
		t.Fatal("duplicate or restart ownership failed")
	}
}
