package main

import (
	"context"
	"io"
	"net"
	"net/http"
	"strconv"
	"testing"
	"time"

	"github.com/stackrox/stackrox-mcp/internal/app"
	"github.com/stackrox/stackrox-mcp/internal/client"
	"github.com/stackrox/stackrox-mcp/internal/config"
	"github.com/stackrox/stackrox-mcp/internal/server"
	"github.com/stackrox/stackrox-mcp/internal/testutil"
	"github.com/stackrox/stackrox-mcp/internal/toolsets"
	"github.com/stretchr/testify/require"
)

func TestGracefulShutdown(t *testing.T) {
	// Set up minimal valid config. config.LoadConfig() validates configuration.
	t.Setenv("STACKROX_MCP__TOOLS__VULNERABILITY__ENABLED", "true")

	cfg, err := config.LoadConfig("")
	require.NoError(t, err)
	require.NotNil(t, cfg)
	cfg.Server.Port = testutil.GetPortForTest(t)

	registry := toolsets.NewRegistry(cfg, app.GetToolsets(cfg, &client.Client{}))
	srv := server.NewServer(cfg, registry)
	ctx, cancel := context.WithCancel(context.Background())

	errChan := make(chan error, 1)

	go func() {
		errChan <- srv.Start(ctx, nil, nil)
	}()

	serverURL := "http://" + net.JoinHostPort(cfg.Server.Address, strconv.Itoa(cfg.Server.Port))
	err = testutil.WaitForServerReady(serverURL, 3*time.Second)
	require.NoError(t, err, "Server should start within timeout")

	// Establish actual HTTP connection to verify server is responding.
	//nolint:gosec,noctx
	resp, err := http.Get(serverURL)
	require.NoError(t, err, "Should be able to establish HTTP connection to server")
	_, err = io.Copy(io.Discard, resp.Body)
	require.NoError(t, resp.Body.Close())
	require.NoError(t, err)

	// Simulate shutdown signal by canceling context.
	cancel()

	// Wait for server to shut down.
	select {
	case err := <-errChan:
		require.NoError(t, err)
	case <-time.After(server.ShutdownTimeout + time.Second):
		t.Fatal("Server did not shut down within timeout period")
	}
}
