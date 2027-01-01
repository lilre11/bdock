# bdock

Run Docker on Windows without Docker Desktop, and manage it from a tiny terminal app written in
[Blood](https://github.com/anomalyco/blood).

![A short film of bdock: it lists the containers by project, S starts the whole shop project, and L follows all its logs together](film.gif)

There are two parts, and you can use either one alone:

- **`setup.sh`** installs Docker Engine inside Ubuntu on WSL2 and can keep it running in the background.
- **`bdock`** is a single 1.5 MB program that lists containers, starts and stops them one by one or a
  whole Compose project at once, follows logs and frees disk space. It talks straight to Docker's socket.

This is a young hobby project on a pre-alpha language. If you want something mature, use
[lazydocker](https://github.com/jesseduffield/lazydocker).

## Install

You need Windows with WSL2, and Ubuntu 24.04 or newer, on x86-64 or ARM64. If you don't have Ubuntu
yet, run `wsl --install -d Ubuntu-24.04` in PowerShell.

Then, inside Ubuntu:

```bash
curl -fsSLO https://raw.githubusercontent.com/lilre11/bdock/main/setup.sh
less setup.sh    # read it first: it uses sudo
bash setup.sh
```

The script asks before it installs packages, adds you to the `docker` group, or creates
`.wslconfig`. It never edits a `.wslconfig` you already have.

Already have Docker on Linux? Skip the script, download `bdock-linux-x86_64` or `bdock-linux-arm64`
from the [latest release](https://github.com/lilre11/bdock/releases/latest) and make it executable.

## Use

Type `bdock` to open the app, or `bdock ls` to print the containers and exit. `bdock ls` writes one
line per container with tab-separated fields: name, image, status, ports and Compose project (empty
when there is none). `bdock ls --json` prints them as a JSON array instead, with each container's id and
state too. `bdock doctor` checks your setup and says how to fix what is wrong.
`bdock --version` prints the version, and running `setup.sh` again updates it.

Containers that `docker compose` started are grouped by project, A to Z, with the project's name in
the PROJECT column; the rest come last. Within each group they are sorted by name, so a recreated
container keeps its place.

![bdock listing seven containers, most of them in two Compose projects](screenshot.svg)

`L`, `S`, `A`, `R` and `D` always act on the whole project, including any of its containers that `/` or `f` hides.

While containers are running, the CPU and MEM columns show how busy each one is, refreshed with the
list. CPU is like `docker stats`: 100% is one full core, so a container using two cores shows 200%.
MEM is the memory it uses, without the file cache the kernel can free at any time.

A status is green while its container runs, and red when its health check is failing. Press `i` to
see why: the details show the last health check's output, the exit code, whether it ran out of memory,
Docker's own error, the restart policy, mounts and networks. They leave out environment variables and
commands, which often hold passwords.

| Key | What it does |
| --- | --- |
| Up, Down | Choose a container |
| `s` | Start it, or stop it after asking |
| `r` | Restart it, after asking |
| `L` | Follow the logs of its whole Compose project together, in order of time, with each line behind its container's name. Stopped containers are included. The other log keys work the same |
| `S` | Stop its whole Compose project after asking, or start it if none of it is running |
| `A` | Start the stopped rest of its Compose project, after asking. What already runs is left alone |
| `R` | Restart its whole Compose project, after asking |
| `D` | Remove its whole Compose project for good, after asking: its containers and the networks Compose made. All of it has to be stopped, and volumes and images are kept |
| Del | Remove it for good, after asking. It has to be stopped, and its volumes are kept |
| `x` | Open a shell in it: bash if it has one, otherwise sh. Type exit to come back |
| `o` | Open its published port in your browser, at http://localhost. With more than one, choose which: Enter opens the chosen one, and `1` to `9` open one at once. UDP ports don't count |
| `i` | Show its details, such as why it stopped or is unhealthy |
| `/` | Find containers by name, image or project. The list narrows as you type; Enter keeps it that way and Esc shows all again |
| `f` | Show only running containers, then only stopped ones, then all |
| `b` | Sort containers by CPU, then memory, then status, then back to project |
| Enter | Follow its logs, from the last 500 lines on. Up and Down scroll, Left and Right show long lines, End follows again. Going up at the top loads 500 older lines each time, up to 5,000 |
| `/` | In the logs, find text in the lines loaded so far. Then `n` goes to older lines with it, `N` to newer ones, and Esc ends the search. When no older line has it, `n` loads more |
| `f` | In the logs, after a search, show only the lines with that text. New ones keep arriving. `f` again or Esc shows all lines |
| `w` | In the logs, wrap long lines onto the next rows, or cut them off again |
| `t` | In the logs, show or hide the time of each line, in UTC |
| `c` | In the logs, copy the lines loaded so far to the clipboard, not only those on the screen. After `f` it copies only the lines with the text, and after `t` each with its time |
| `s` | In the logs, save the same lines to a new file in the folder you started bdock in. Only you can read it, because logs can hold secrets |
| `d` | Show disk use, and the volumes no container uses; `i` shows such images instead, `n` such networks and `v` the volumes again. Then `p` cleans up and Del removes the chosen volume, image or network, each after asking |
| `?` | Show the keys of the current screen |
| Esc, `q` | Go back, quit |

The shell and the project keys run the `docker` command, which `setup.sh` installs, on the same socket
as bdock. If the shell could not open, the note at the bottom says so with docker's exit code. The
project keys also need Docker Compose, which it installs too. They work without the
compose file and follow its start order. As with `docker compose`, starting or restarting a project
also runs its finished one-off containers again.

![The logs of a whole project with their times, in a search for the word error](logs.svg)

Under WSL, `o` and `c` use Windows' own `explorer.exe` and `clip.exe`. On a Linux desktop, `o` uses
`xdg-open`, and `c` uses `wl-copy` (from `wl-clipboard`) on Wayland, or `xclip` or `xsel` on X11.
Without a desktop, the note for `o` shows the address to open yourself.

Some tools give their containers only Compose's project label, so `docker compose` can't find them.
bdock still groups them, and there `S`, `A`, `R` and `D` act on each container directly, A to Z by name,
without the `docker` command. `D` keeps their network.

If something doesn't work, run `bdock doctor`. It checks systemd, Docker and your permission to use it,
Docker Desktop, the `docker` command and Compose, and changes nothing. It exits with 1 if something
keeps bdock from working. When you report a problem, please include what it prints.

bdock remembers the order of the list and whether logs are wrapped and show times, in
`~/.config/bdock/settings.json`. Delete that file to start afresh.

Set `BDOCK_SOCKET` to use a socket other than `/var/run/docker.sock`.

## Good to know

- **Clean-up is careful on purpose.** It removes only untagged images that no container uses, and build
  cache. Unlike `docker system prune`, it keeps stopped containers, because one may hold the only copy
  of its data, and networks, because a stopped container can't start again without its own. To remove
  a finished Compose project's containers and networks, stop it with `S` and press `D`. Volumes are
  never cleaned up in bulk: on the disk screen, Del removes one you no longer need, such as one left by
  a project you removed with `D`. Tagged images aren't cleaned up either: press `i` on the disk screen
  to see the ones no container uses, largest first, and Del removes one. Press `n` there for the
  networks no container uses, not even a stopped one, and Del removes one of those.
- **Docker access is powerful.** Anyone in the `docker` group effectively has root inside that Ubuntu, and
  Ubuntu can normally reach your Windows files. This is true of any Docker setup like this one. Only run
  images you trust.
- **It is separate from Docker Desktop.** Images, containers and volumes don't carry over. If you keep
  Docker Desktop, turn off its WSL integration for this Ubuntu so the two don't clash.
- **Keep projects inside Ubuntu**, such as in `~/projects`. Files under `/mnt/c` are much slower.
- **Keep-running uses memory** until you run `wsl --shutdown`, which also stops your containers. Delete
  the two timeout lines from `%USERPROFILE%\.wslconfig` to undo it.
- **ARM64 is new.** The tests run on ARM64 Linux, but nobody has tried `setup.sh` on Windows on ARM yet.

## Build it yourself

Install Blood 0.0.25 and `sudo apt install clang lld`, then run `bash build.sh`. It runs the tests, builds
`bdock` and installs it into `~/.local/bin`. `bash release.sh` builds the portable downloads in Docker.
Pushing a version tag, such as `v0.6.0`, makes GitHub run it and draft a release with the result.

| File | What's in it |
| --- | --- |
| `docker.blood` | The Docker client: HTTP over a Unix socket, and reading the replies |
| `main.blood` | The app: screens, keys and background tasks |
| `logs.blood` | The log screen |
| `settings.blood` | What bdock remembers between two runs |
| `doctor.blood` | The checks of `bdock doctor` |
| `*_tests.blood` | Tests. They need no Docker |

## License

[MIT](LICENSE). The download also contains parts of Blood; their licenses are in
`THIRD-PARTY-LICENSES.txt` in each release. Not affiliated with Docker, Inc.
