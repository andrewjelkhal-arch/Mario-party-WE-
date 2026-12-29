// Party Link serves one private room while its desktop game is running.
// The parent owns stdin. EOF (including an unexpected parent exit) closes
// the service. No URL, identifier or key is written to a log or a file.
package main

import (
	"bufio"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net"
	"net/netip"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"time"

	"rsc.io/qr"
)

const maxSeats = 8

type request struct {
	Address  string `json:"address"`
	Upstream int    `json:"upstream"`
	Content  string `json:"content"`
}
type message struct {
	Stopping bool   `json:"stopping"`
	Key      string `json:"key"`
	Serial   int    `json:"serial"`
}
type reply struct {
	Event  string `json:"event"`
	Port   int    `json:"port,omitempty"`
	Serial int    `json:"serial,omitempty"`
	Size   int    `json:"size,omitempty"`
	Grid   string `json:"grid,omitempty"`
}

func code(origin string, ask message) (reply, error) {
	if ask.Serial <= 0 || len(ask.Key) != 8 || strings.Trim(ask.Key, "0123456789ABCDEF") != "" {
		return reply{}, errors.New("invalid request")
	}
	picture, err := qr.Encode(origin+"/#"+ask.Key, qr.M)
	if err != nil {
		return reply{}, err
	}
	var grid strings.Builder
	for y := 0; y < picture.Size; y++ {
		for x := 0; x < picture.Size; x++ {
			if picture.Black(x, y) {
				grid.WriteByte('1')
			} else {
				grid.WriteByte('0')
			}
		}
	}
	return reply{Event: "code", Serial: ask.Serial, Size: picture.Size, Grid: grid.String()}, nil
}

func (r request) valid() bool {
	ip, err := netip.ParseAddr(r.Address)
	return err == nil && ip.Is4() && (ip.IsPrivate() || r.Address == "127.0.0.1") &&
		r.Upstream >= 1024 && r.Upstream <= 65535 && len(r.Content) == 64
}

func run(stdin io.Reader, stdout io.Writer, webRoot string) string {
	scanner := bufio.NewScanner(stdin)
	scanner.Buffer(make([]byte, 512), 2048)
	var r request
	if !scanner.Scan() || json.Unmarshal(scanner.Bytes(), &r) != nil || !r.valid() {
		return "settings"
	}
	data, err := loadPages(webRoot, r.Content)
	if err != nil {
		return "files"
	}
	// Let the OS choose an unused port on this address, never all interfaces.
	ln, err := net.Listen("tcp4", net.JoinHostPort(r.Address, "0"))
	if err != nil {
		return "network"
	}
	defer ln.Close()
	authority := ln.Addr().String()
	upstream := net.JoinHostPort("127.0.0.1", strconv.Itoa(r.Upstream))
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()
	service := server(ctx, authority, upstream, data)
	defer service.Close()
	failure := make(chan struct{})
	go func() { _ = service.Serve(bounded(ln, 12*maxSeats)); close(failure) }()
	emit := json.NewEncoder(stdout)
	if emit.Encode(reply{Event: "ready", Port: ln.Addr().(*net.TCPAddr).Port}) != nil {
		return ""
	}
	commands := make(chan message)
	go func() {
		defer close(commands)
		for scanner.Scan() {
			var m message
			if json.Unmarshal(scanner.Bytes(), &m) != nil {
				return
			}
			select {
			case commands <- m:
			case <-ctx.Done():
				return
			}
		}
	}()
	for {
		select {
		case <-failure:
			return "network"
		case m, ok := <-commands:
			if !ok {
				return ""
			}
			if m.Stopping {
				// Stop accepting HTTP and new upgrades immediately. The upgraded
				// sockets have their own lifetime and can drain the closing notice.
				_ = service.Close()
				select {
				case <-commands:
				case <-time.After(2 * time.Second):
				}
				return ""
			}
			result, err := code("http://"+authority, m)
			if err != nil {
				return "settings"
			}
			if emit.Encode(result) != nil {
				return ""
			}
		}
	}
}

func main() {
	location, err := os.Executable()
	if err != nil {
		return
	}
	result := run(os.Stdin, os.Stdout, filepath.Join(filepath.Dir(location), "Web"))
	if result != "" {
		fmt.Fprintf(os.Stdout, "{\"event\":%q}\n", result)
	}
}
