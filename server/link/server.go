package main

import (
	"context"
	"encoding/base64"
	"io"
	"log"
	"net"
	"net/http"
	"net/http/httputil"
	"net/url"
	"strings"
	"sync"
	"time"
)

// Bound open connections including upgraded sockets and idle HTTP clients.
type cappedListener struct {
	net.Listener
	open chan struct{}
}
type tracked struct {
	net.Conn
	release sync.Once
	open    chan struct{}
}

func (c *tracked) Close() error {
	err := c.Conn.Close()
	c.release.Do(func() { <-c.open })
	return err
}
func bounded(l net.Listener, n int) net.Listener { return &cappedListener{l, make(chan struct{}, n)} }
func (l *cappedListener) Accept() (net.Conn, error) {
	for {
		conn, err := l.Listener.Accept()
		if err != nil {
			return nil, err
		}
		select {
		case l.open <- struct{}{}:
			return &tracked{Conn: conn, open: l.open}, nil
		default:
			conn.Close()
		}
	}
}

func socketRequest(r *http.Request, authority string) bool {
	key, err := base64.StdEncoding.DecodeString(r.Header.Get("Sec-WebSocket-Key"))
	origins := r.Header.Values("Origin")
	return r.Method == "GET" && r.RequestURI == "/room" &&
		(len(origins) == 0 || len(origins) == 1 && origins[0] == "http://"+authority) &&
		strings.EqualFold(r.Header.Get("Upgrade"), "websocket") &&
		r.Header.Get("Sec-WebSocket-Version") == "13" &&
		len(r.Header.Values("Sec-WebSocket-Key")) == 1 && err == nil && len(key) == 16
}

// The web bundle and the socket share one origin. The only possible
// upstream is a loopback service chosen over the desktop game's pipe.
func server(ctx context.Context, authority, upstream string, data pages) *http.Server {
	quiet := log.New(io.Discard, "", 0)
	proxy := httputil.ReverseProxy{
		ErrorLog:  quiet,
		Transport: &http.Transport{DialContext: (&net.Dialer{Timeout: 3 * time.Second}).DialContext, ResponseHeaderTimeout: 8 * time.Second, DisableCompression: true, DisableKeepAlives: true},
		Rewrite: func(req *httputil.ProxyRequest) {
			req.Out.URL = &url.URL{Scheme: "http", Host: upstream, Path: "/room"}
			req.Out.Host = upstream
			req.Out.Header = make(http.Header)
			req.Out.Header.Set("Connection", "Upgrade")
			req.Out.Header.Set("Upgrade", "websocket")
			req.Out.Header.Set("Sec-WebSocket-Version", "13")
			req.Out.Header.Set("Sec-WebSocket-Key", req.In.Header.Get("Sec-WebSocket-Key"))
		},
	}
	sockets := make(chan struct{}, maxSeats+4)
	handler := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Host != authority || r.URL.IsAbs() || r.ContentLength != 0 || len(r.TransferEncoding) > 0 ||
			(r.Method != "GET" && r.Method != "HEAD") {
			w.WriteHeader(http.StatusForbidden)
			return
		}
		path := r.URL.EscapedPath()
		if path == "/room" || r.Header.Get("Upgrade") != "" {
			if !socketRequest(r, authority) {
				w.WriteHeader(http.StatusForbidden)
				return
			}
			select {
			case sockets <- struct{}{}:
				defer func() { <-sockets }()
			default:
				w.WriteHeader(http.StatusServiceUnavailable)
				return
			}
			proxy.ServeHTTP(w, r)
			return
		}
		if path == "/" {
			path = "/index.html"
		}
		p, ok := data[path]
		if !ok {
			w.WriteHeader(http.StatusNotFound)
			return
		}
		p.serve(w, r)
	})
	return &http.Server{
		Handler: handler, ErrorLog: quiet,
		BaseContext:       func(net.Listener) context.Context { return ctx },
		ReadHeaderTimeout: 5 * time.Second, ReadTimeout: 10 * time.Second, IdleTimeout: 20 * time.Second,
		WriteTimeout: 120 * time.Second, MaxHeaderBytes: 8192,
	}
}
