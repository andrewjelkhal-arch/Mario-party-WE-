package main

import (
	"bufio"
	"bytes"
	"compress/gzip"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"testing"
	"time"
)

func fixture(t *testing.T) (string, string) {
	t.Helper()
	dir := t.TempDir()
	files := make([]string, 0, len(names))
	for k := range names {
		files = append(files, k)
	}
	sort.Strings(files)
	stamp := sha256.New()
	for _, k := range files {
		raw := []byte(k + " test payload")
		if k == "index.html" {
			raw = []byte(`<html data-party-mode="service">`)
		}
		if err := os.WriteFile(filepath.Join(dir, k), raw, 0600); err != nil {
			t.Fatal(err)
		}
		hash := sha256.Sum256(raw)
		stamp.Write(hash[:])
	}
	return dir, hex.EncodeToString(stamp.Sum(nil))
}

func TestSelection(t *testing.T) {
	for address, ok := range map[string]bool{
		"127.0.0.1": true, "192.168.2.3": true, "10.0.3.1": true, "172.16.0.2": true, "172.31.250.10": true,
		"172.32.0.1": false, "": false, "0.0.0.0": false, "203.0.113.54": false, "::": false, "::1": false,
	} {
		r := request{address, 1234, strings.Repeat("a", 64)}
		if r.valid() != ok {
			t.Error(address)
		}
	}
	for _, s := range []string{"", "ABCDEFGH", "a33aabcd", "0000", "FA1E6666F"} {
		if _, err := code("http://127.0.0.1:8787", message{Key: s, Serial: 1}); err == nil {
			t.Error("bad key")
		}
	}
}

func TestWeb(t *testing.T) {
	dir, stamp := fixture(t)
	if _, err := loadPages(dir, strings.Repeat("0", 64)); err == nil {
		t.Fatal("stale package")
	}
	data, err := loadPages(dir, stamp)
	if err != nil {
		t.Fatal(err)
	}
	const authority = "127.0.0.1:4555"
	serve := server(context.Background(), authority, "127.0.0.1:65535", data)
	call := func(method, path string, headers map[string]string) *httptest.ResponseRecorder {
		q := httptest.NewRequest(method, path, nil)
		q.Host = authority
		for k, v := range headers {
			if k == "host" {
				q.Host = v
			} else {
				q.Header.Set(k, v)
			}
		}
		w := httptest.NewRecorder()
		serve.Handler.ServeHTTP(w, q)
		return w
	}
	for _, test := range []struct {
		method, path string
		headers      map[string]string
		want         int
	}{
		{"GET", "/", nil, 200}, {"GET", "/index.html?render=1", nil, 200},
		{"GET", "/other.txt", nil, 404}, {"POST", "/", nil, 403}, {"GET", "/", map[string]string{"host": "different.invalid"}, 403},
		{"GET", "/room", nil, 403}, {"HEAD", "/room", nil, 403}, {"GET", "/index.wasm", map[string]string{"Upgrade": "websocket"}, 403},
	} {
		if got := call(test.method, test.path, test.headers).Code; got != test.want {
			t.Error(test, got)
		}
	}
	if !strings.Contains(call("GET", "/", nil).Body.String(), `data-party-mode="guest"`) {
		t.Error("join-only page")
	}
	for name, p := range data {
		w := call("HEAD", name, nil)
		if w.Code != 200 || w.Body.Len() != 0 || w.Header().Get("Content-Type") != p.kind || w.Header().Get("Referrer-Policy") != "no-referrer" {
			t.Error("head", name)
		}
		tag := w.Header().Get("ETag")
		if tag == "" || call("GET", name, map[string]string{"If-None-Match": tag}).Code != 304 {
			t.Error("cache", name)
		}
		w = call("GET", name, map[string]string{"Accept-Encoding": "br,gzip;q=0.0"})
		if !bytes.Equal(w.Body.Bytes(), p.raw) {
			t.Error("identity", name)
		}
		if p.kind == "image/png" {
			continue
		}
		w = call("GET", name, map[string]string{"Accept-Encoding": "gzip"})
		if w.Code != 200 || w.Header().Get("Content-Encoding") != "gzip" {
			t.Fatal(name)
		}
		gz, err := gzip.NewReader(w.Body)
		if err != nil {
			t.Fatal(err)
		}
		raw, err := io.ReadAll(gz)
		if err != nil || !bytes.Equal(raw, p.raw) {
			t.Error(name, err)
		}
		gz.Close()
	}
}

func TestOrigins(t *testing.T) {
	const a = "127.0.0.1:8787"
	for origin, ok := range map[string]bool{"": true, "http://127.0.0.1:8787": true, "https://elsewhere.invalid": false, "null": false, "http://127.0.0.1:1278": false} {
		r := httptest.NewRequest("GET", "/room", nil)
		r.Header.Set("Sec-WebSocket-Key", "AAECAwQFBgcICQoLDA0ODw==")
		r.Header.Set("Sec-WebSocket-Version", "13")
		r.Header.Set("Upgrade", "websocket")
		if origin != "" {
			r.Header.Set("Origin", origin)
		}
		if socketRequest(r, a) != ok {
			t.Error(origin)
		}
	}
}

func TestLifetime(t *testing.T) {
	dir, stamp := fixture(t)
	read, send := io.Pipe()
	fromHost, write := io.Pipe()
	defer send.Close()
	defer fromHost.Close()
	ended := make(chan string, 1)
	go func() { ended <- run(read, write, dir) }()
	recv := json.NewDecoder(bufio.NewReader(fromHost))
	enc := json.NewEncoder(send)
	var ready reply
	if err := enc.Encode(request{"127.0.0.1", 4444, stamp}); err != nil {
		t.Fatal(err)
	}
	if err := recv.Decode(&ready); err != nil || ready.Event != "ready" || ready.Port <= 1024 {
		t.Fatal(err, ready)
	}
	for i := 1; i < 3; i++ {
		if err := enc.Encode(message{Key: "E3ACD42B", Serial: i}); err != nil {
			t.Fatal(err)
		}
		var code reply
		if err := recv.Decode(&code); err != nil || code.Event != "code" || code.Serial != i || code.Size*code.Size != len(code.Grid) || strings.Trim(code.Grid, "01") != "" {
			t.Fatal("scan request", err)
		}
	}
	addr := net.JoinHostPort("127.0.0.1", strconv.Itoa(ready.Port))
	client := http.Client{Timeout: time.Second, Transport: &http.Transport{DisableKeepAlives: true}}
	res, err := client.Get("http://" + addr + "/")
	if err != nil || res.StatusCode != 200 {
		t.Fatal("loopback unavailable", err)
	}
	res.Body.Close()
	if err := enc.Encode(message{Stopping: true}); err != nil {
		t.Fatal(err)
	}
	deadline := time.Now().Add(time.Second)
	for {
		test, err := net.DialTimeout("tcp4", addr, 500*time.Millisecond)
		if err != nil {
			break
		}
		test.Close()
		if time.Now().After(deadline) {
			t.Fatal("still accepting callers")
		}
		time.Sleep(time.Millisecond)
	}
	select {
	case <-ended:
		t.Error("did not let connected users drain")
	default:
	}
	send.Close()
	select {
	case result := <-ended:
		if result != "" {
			t.Error(result)
		}
	case <-time.After(2 * time.Second):
		t.Error("listener outlived parent")
	}
	conn, err := net.DialTimeout("tcp4", addr, time.Second)
	if err == nil {
		conn.Close()
		t.Error("listener still open")
	}
}

func TestPrivateInvite(t *testing.T) {
	q, err := code("http://192.168.100.111:42886", message{Key: "ABCD1234", Serial: 1})
	if err != nil || q.Serial != 1 || q.Size > 53 || q.Size*q.Size != len(q.Grid) {
		t.Fatal("invite rendering")
	}
	// Optional fake invitation for the Godot layout and scan checks.
	if os.Getenv("PARTY_QR_SAMPLE") == "1" {
		buf, err := json.Marshal(q)
		if err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile("../../build/qr-sample.json", buf, 0600); err != nil {
			t.Fatal(err)
		}
	}
}
