# herdr-machine-colours

For people who run agents on several machines in one [Herdr](https://herdr.dev) window.

- **A colour per machine.** Each agent shows its pane name in the colour of the machine it runs on, so the machine name no longer takes up space. The machines list uses the same colours.
- **A bar that follows you.** The top-right corner shows the load, memory, swap and network of the machine you are looking at, not of the one you are sitting at.
- **Instant typing** on remote machines, the same as in [herdr-instant-typing](https://github.com/Wisammad/herdr-instant-typing).

```
GO │ LOAD 7.74/24 │ MEM 9.7/126G normal │ SWAP 3.0/16.0G │ ↓51.8M ↑379k
```

`GO` means there is room for more work. `BUSY` means the load is above the number of cores or memory is getting low. `WAIT` means the load is above twice the cores or memory is almost gone.

The small percentage some people show next to each agent comes from [Agent Resource Badges](https://github.com/dlepold/herdr-agent-resource-badges).

## Install

You need Herdr 0.9.5 on a Mac or Linux.

```sh
herdr plugin install Wisammad/herdr-machine-colours
```

**This replaces your `herdr` program.** Herdr plugins cannot change how the lists are drawn, so the plugin downloads a patched Herdr 0.9.5, checks it, and keeps yours next to it. Use this or herdr-instant-typing, not both: whichever you install last is the one you get.

Then:

1. Copy what you want from [`config.toml`](config.toml) into `~/.config/herdr/config.toml`. If you already have a `[ui]` or `[theme.custom]` section, add the lines to it instead of a second one. Change `my-server` and `my-pi` to your machines' names as Herdr shows them. The machine you sit at is `Local`.
2. Run `herdr server reload-config`.
3. Close the Herdr window (prefix, then `q`) and run `herdr` again. Your agents keep running.

### The bar on your other machines

Every machine makes its own bar, so each one needs the script and the two `tab_bar_right` lines. The patched Herdr is not needed there. On each machine:

```sh
mkdir -p ~/.config/herdr
curl -fsSL https://raw.githubusercontent.com/Wisammad/herdr-machine-colours/v1.0.0/bar.sh -o ~/.config/herdr/machine-bar.sh
chmod +x ~/.config/herdr/machine-bar.sh
```

Add `tab_bar_right` and `tab_bar_right_separator` to that machine's `~/.config/herdr/config.toml` and run `herdr server reload-config` there.

## Go back

```sh
mv "$(command -v herdr).original" "$(command -v herdr)"
herdr plugin uninstall wisammad.machine-colours
rm ~/.config/herdr/machine-bar.sh
```

Then remove the lines you added to `config.toml`.

## Good to know

- **Still slow:** typing in one of Herdr's popup terminals, Enter, and edits in the middle of a line.
- **Passwords:** a password typed at a remote prompt can show on your screen for up to 5 seconds. To avoid that, add this to `config.toml`. The first letters you type are then slower. `"off"` turns instant typing off.

  ```toml
  [remote]
  predictive_echo = "adaptive"
  ```
- `herdr update` replaces this build, and a newer Herdr needs a newer version of this plugin. After an update, delete `herdr.original` instead of going back to it.
- On a connection that freezes now and then, typed text can occasionally jump back for a moment before it settles.
- On Linux the bar's network part looks for an IPv4 connection. A machine with only IPv6 shows `offline`.
- The downloads are built [on GitHub](.github/workflows/release.yml) from Herdr's own source plus [two](instant-typing.patch) [patches](machine-colours.patch). To build it yourself, clone this repo and run `./build.sh` (needs Rust, Git and Python 3).

## Credit

The typing part is built on [Abhinav-ranish's predictive echo commit](https://github.com/Abhinav-ranish/herdr/commit/793969c88cdd7968ee4c746018195d21240c5514). The Mac memory and traffic readings come from [Tomasz Jaśkiewicz's herdr-macos-statusbar](https://github.com/tomajask/herdr-macos-statusbar) ([MIT](LICENSE-macos-statusbar)). Not affiliated with Herdr. Apache 2.0, like Herdr.
