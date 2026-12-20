# AIHerd for macOS

Choose one installation on macOS 14 or later. Both the formula and the
desktop app provide `aih` on Apple Silicon and Intel Macs.

## Install the command line only

```sh
brew install aiherd-dev/aiherd/aih
```

This formula puts only `aih` on your PATH. It keeps the terminal helpers
private and installs no desktop app or login service. If you already have
AIHerd.app, use its bundled `aih` or uninstall the cask before switching.

To host a tunnel, leave `aih serve` running. Sign in through the gateway
in a second terminal.

```sh
aih login --socket "$(getconf DARWIN_USER_TEMP_DIR)aiherd.sock"
```

For SSH, file sharing and local web apps, follow the
[setup guide and examples](https://aih.dev/#setup).

```sh
brew upgrade aiherd-dev/aiherd/aih
brew uninstall aiherd-dev/aiherd/aih
```

## Install the desktop app

```sh
brew install --cask aiherd-dev/aiherd/aiherd
```

The cask installs AIHerd.app in Applications, links its bundled CLI and starts
a login service. Open AIHerd.app to view your terminal sessions.

## What runs offline

Everything except the summarizer's weights. There is **no Python involved**: the
LLM runs inside `aih` itself through llama.cpp (Metal on Apple Silicon), so the
only thing a first run fetches is the GGUF model — about 2.5 GB from Hugging
Face, into `~/Library/Application Support/aiherd/models`, and only when the
stable-terminal summarizer actually triggers. The download resumes if it is
interrupted, and the dashboard shows its progress on the pane that started it.

That feature needs Apple Silicon with ≥16 GB; elsewhere it stays off and the
rest of the app works normally.

Point it at a different model, or turn it off, with `AIHERD_SUMMARIZER`. It takes
a Hugging Face **GGUF** repo, optionally with an explicit filename — without one,
`<repo>-Q4_K_M.gguf` is assumed:

```sh
AIHERD_SUMMARIZER=off aih serve                                     # no LLM at all
AIHERD_SUMMARIZER=unsloth/Qwen3-14B-GGUF aih serve                  # bigger judge
AIHERD_SUMMARIZER=unsloth/Qwen3-14B-GGUF:Qwen3-14B-Q5_K_M.gguf aih serve
```

MLX repos (`mlx-community/...`) no longer work — that was the old Python engine.

## Signing and notarization

The universal CLI archive and the desktop app are notarized by Apple. The CLI
and both helpers carry Developer ID signatures from team `QNHETPLPPW`.
To verify the installed formula, run `brew test aiherd-dev/aiherd/aih`.

## Uninstall the desktop app

```sh
brew uninstall --cask aiherd          # removes the app, CLI and bundled assets
brew uninstall --zap --cask aiherd    # also removes the text index and logs
```
