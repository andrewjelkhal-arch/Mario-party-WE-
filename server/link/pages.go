package main

import (
	"bytes"
	"compress/gzip"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"net/http"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"time"
)

// Ship a fixed set. No request path ever reaches the file system.
var names = map[string]string{
	"index.html":                      "text/html; charset=UTF-8",
	"index.js":                        "text/javascript; charset=UTF-8",
	"index.audio.worklet.js":          "text/javascript; charset=UTF-8",
	"index.audio.position.worklet.js": "text/javascript; charset=UTF-8",
	"index.wasm":                      "application/wasm",
	"index.pck":                       "application/octet-stream",
	"index.png":                       "image/png",
	"index.icon.png":                  "image/png",
	"index.apple-touch-icon.png":      "image/png",
}

type page struct {
	raw    []byte
	packed []byte
	etag   string
	kind   string
}
type pages map[string]page

// The exporter records SHA256 over the ordered list of raw file digests.
// Match the installed game before opening the network listener.
func loadPages(dir, want string) (pages, error) {
	files := make([]string, 0, len(names))
	for name := range names {
		files = append(files, name)
	}
	sort.Strings(files)
	stamp := sha256.New()
	result := pages{}
	for _, name := range files {
		path := filepath.Join(dir, name)
		info, err := os.Lstat(path)
		if err != nil || !info.Mode().IsRegular() || info.Size() <= 0 || info.Size() > 96<<20 {
			return nil, errors.New("file unavailable")
		}
		raw, err := os.ReadFile(path)
		if err != nil {
			return nil, err
		}
		sum := sha256.Sum256(raw)
		stamp.Write(sum[:])
		result["/"+name] = page{raw: raw, kind: names[name]}
	}
	if hex.EncodeToString(stamp.Sum(nil)) != want {
		return nil, errors.New("wrong export")
	}
	for path, p := range result {
		if path == "/index.html" {
			p.raw = bytes.Replace(p.raw, []byte(`data-party-mode="service"`), []byte(`data-party-mode="guest"`), 1)
		}
		p.etag = fmt.Sprintf(`W/"%x"`, sha256.Sum256(p.raw))
		if p.kind != "image/png" {
			var buf bytes.Buffer
			writer, _ := gzip.NewWriterLevel(&buf, gzip.BestSpeed)
			if _, err := writer.Write(p.raw); err != nil {
				return nil, err
			}
			if err := writer.Close(); err != nil {
				return nil, err
			}
			p.packed = buf.Bytes()
		}
		result[path] = p
	}
	return result, nil
}

func acceptsGzip(raw string) bool {
	for _, el := range strings.Split(strings.ToLower(raw), ",") {
		name, params, _ := strings.Cut(strings.TrimSpace(el), ";")
		if strings.TrimSpace(name) != "gzip" {
			continue
		}
		if params == "" {
			return true
		}
		key, q, _ := strings.Cut(strings.TrimSpace(params), "=")
		f, err := strconv.ParseFloat(strings.TrimSpace(q), 64)
		return strings.TrimSpace(key) == "q" && err == nil && f > 0 && f <= 1
	}
	return false
}

func (p page) serve(w http.ResponseWriter, r *http.Request) {
	h := w.Header()
	h.Set("Content-Type", p.kind)
	h.Set("Cache-Control", "private, no-cache")
	h.Set("Vary", "Accept-Encoding")
	h.Set("ETag", p.etag)
	h.Set("X-Frame-Options", "DENY")
	h.Set("X-Content-Type-Options", "nosniff")
	h.Set("Cross-Origin-Resource-Policy", "same-origin")
	h.Set("Referrer-Policy", "no-referrer")
	h.Set("Permissions-Policy", "camera=(), microphone=(), geolocation=()")
	data := p.raw
	if len(p.packed) > 0 && acceptsGzip(r.Header.Get("Accept-Encoding")) {
		h.Set("Content-Encoding", "gzip")
		data = p.packed
	}
	// Full, immutable representations. ServeContent handles HTTP validators.
	r.Header.Del("Range")
	h.Set("Content-Length", strconv.Itoa(len(data)))
	http.ServeContent(w, r, "", time.Time{}, bytes.NewReader(data))
}
