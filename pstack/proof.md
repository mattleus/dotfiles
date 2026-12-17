# Recording proof

How to record a UI or CLI change and attach the recording to its PR, on this machine, in any harness. pstack's `control-ui` and `control-cli` skills say how to drive the app. This file says what records it and where the recording goes.

This file is managed by `pstack.nix` in the dotfiles repo. Edit it there, not here.

## Record

| Surface | Harness | Record with |
| --- | --- | --- |
| Web app | North Code | `preview_open` the dev server, `preview_recording_start`, drive it with `preview_act`, then `preview_recording_stop`. It returns the file path. |
| Web app, Electron, or a CDP port | any | Playwright, installed globally with its Chromium. Launch with `recordVideo: { dir, size }` on the context and close the context to write the `.webm`. Run the probe as CommonJS with `NODE_PATH="$(npm root -g)" node probe.cjs`, because ESM ignores `NODE_PATH`. |
| CLI or TUI | any | `vhs`. Write a `.tape` that sets `Output demo.mp4` (or `.gif`), a fixed `Set Width`, `Set Height` and `Set FontSize`, then `Type`, `Enter`, `Sleep` and `Wait+Screen /regex/` steps, and run `vhs demo.tape`. Plain `Wait` matches only the last line, which is usually the prompt again. The tape is the reproducible proof: commit it next to the change when the repo keeps demos, or attach it with the video. Drive interactive checks without recording through `tmux` per `control-cli`. |
| Native macOS app | any | `screencapture -v -V <seconds> out.mov`. It needs Screen Recording permission for the terminal running the agent. Ask the user once if it fails. |

Show the change, not the setup. Start on the state just before the change and stop once the result is on screen. Keep clips under about 30 seconds. Record the base branch the same way when a before and after makes the point.

Convert and trim with `ffmpeg`:

- To mp4: `ffmpeg -i in.webm -c:v libx264 -pix_fmt yuv420p -movflags +faststart out.mp4`
- To a small gif: `ffmpeg -i in.mp4 -vf "fps=12,scale=960:-1:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse" out.gif`
- To trim: `ffmpeg -ss 2 -to 14 -i in.mp4 -c copy out.mp4`

## Attach to the PR

GitHub has no API for the attachments its web editor makes. Run `pr-media <pr-url> <files>...` instead. A bare PR number works only inside the repo's checkout. The active `gh` account needs push access to the PR's repo; `pr-media` says so and stops when it doesn't. It uploads the files to the `pr-media` prerelease in the PR's repo and prints Markdown: images and gifs inline, videos as links. Put that Markdown in the PR body's verification section, or pass `--comment` to post it as a comment. Attach a gif for the inline view and the mp4 for full quality. Re-running with the same file name replaces the asset and keeps the link.

Never commit recordings to the branch under review. If `pr-media` can't create the release (no write access to the repo), say so and give the user the local file paths.
