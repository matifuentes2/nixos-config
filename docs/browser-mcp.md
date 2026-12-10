# Pi browser routing

For browser work in T3 Code, Pi uses the built-in browser by default. It checks
`preview_status` and opens a task tab with `preview_open` when needed. The
[`pr-review-goal` skill](pr-review-goal.md) uses this browser for runtime
validation and reports preview failures as setup blockers.

Home Manager installs the routing instructions from
`pi-prompts/browser-routing.md` into `~/.pi/agent/APPEND_SYSTEM.md`.

## Chrome DevTools

The shared configuration reserves the `chrome-devtools` MCP server for
performance traces, CPU or memory profiling, other DevTools diagnostics, or
explicit requests. Its wrapper uses `--autoConnect --channel=stable` to reuse
the running Chrome profile, with explicit page-ID routing and sensitive
network-header redaction.

Enable remote debugging at `chrome://inspect/#remote-debugging` and approve
Chrome's connection prompt. Verify the connected profile and identify the task
tab before collecting diagnostics.
