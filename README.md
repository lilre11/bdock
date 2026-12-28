# bdock

Run Docker on Windows without Docker Desktop, and manage it from a tiny terminal app written in
[Blood](https://github.com/anomalyco/blood).

![bdock listing four containers](screenshot.svg)

There are two parts, and you can use either one alone:

- **`setup.sh`** installs Docker Engine inside Ubuntu on WSL2 and can keep it running in the background.
- **`bdock`** is a single 1.2 MB program that lists containers, starts and stops them, follows logs and
  frees disk space. It talks straight to Docker's socket.

This is a young hobby project on a pre-alpha language. If you want something mature, use
[lazydocker](https://github.com/jesseduffield/lazydocker).

## Install

You need Windows with WSL2, and Ubuntu 24.04 or newer on x86-64. If you don't have Ubuntu yet, run
`wsl --install -d Ubuntu-24.04` in PowerShell.

Then, inside Ubuntu:

```bash
curl -fsSLO https://raw.githubusercontent.com/lilre11/bdock/main/setup.sh
less setup.sh    # read it first: it uses sudo
bash setup.sh
```

The script asks before it installs packages, adds you to the `docker` group, or creates
`.wslconfig`. It never edits a `.wslconfig` you already have.

Already have Docker on Linux? Skip the script, download `bdock-linux-x86_64` from the
[latest release](https://github.com/lilre11/bdock/releases/latest) and make it executable.

## Use

Type `bdock` to open the app, or `bdock ls` to print the containers and exit. `bdock ls` writes one
line per container with tab-separated fields: name, image, status, ports and Compose project (empty
when there is none).

Containers that `docker compose` started are grouped by project, A to Z, with the project's name in
the PROJECT column; the rest come last. Within each group they are sorted by name, so a recreated
container keeps its place.

While containers are running, the CPU and MEM columns show how busy each one is, refreshed with the
list. CPU is like `docker stats`: 100% is one full core, so a container using two cores shows 200%.
MEM is the memory it uses, without the file cache the kernel can free at any time.

| Key | What it does |
| --- | --- |
| Up, Down | Choose a container |
| `s` | Start it, or stop it after asking |
| `r` | Restart it, after asking |
| `x` | Open a shell in it: bash if it has one, otherwise sh. Type exit to come back |
| Enter | Follow its logs. Up and Down scroll, Left and Right show long lines, End follows again |
| `d` | Show disk use. Then `p` cleans up, after asking |
| Esc, `q` | Go back, quit |

The shell runs the `docker` command, which `setup.sh` installs, on the same socket as bdock.

Set `BDOCK_SOCKET` to use a socket other than `/var/run/docker.sock`.

## Good to know

- **Clean-up is careful on purpose.** It removes only untagged images that no container uses, and build
  cache. Unlike `docker system prune`, it keeps stopped containers, because one may hold the only copy
  of its data, and networks, because a stopped container can't start again without its own.
- **Docker access is powerful.** Anyone in the `docker` group effectively has root inside that Ubuntu, and
  Ubuntu can normally reach your Windows files. This is true of any Docker setup like this one. Only run
  images you trust.
- **It is separate from Docker Desktop.** Images, containers and volumes don't carry over. If you keep
  Docker Desktop, turn off its WSL integration for this Ubuntu so the two don't clash.
- **Keep projects inside Ubuntu**, such as in `~/projects`. Files under `/mnt/c` are much slower.
- **Keep-running uses memory** until you run `wsl --shutdown`, which also stops your containers. Delete
  the two timeout lines from `%USERPROFILE%\.wslconfig` to undo it.
- **Not there yet:** ARM.

## Build it yourself

Install Blood 0.0.25 and `sudo apt install clang lld`, then run `bash build.sh`. It runs the tests, builds
`bdock` and installs it into `~/.local/bin`. `bash release.sh` builds the portable download in Docker.

| File | What's in it |
| --- | --- |
| `docker.blood` | The Docker client: HTTP over a Unix socket, and reading the replies |
| `main.blood` | The app: screens, keys and background tasks |
| `*_tests.blood` | Tests. They need no Docker |

## License

[MIT](LICENSE). The download also contains parts of Blood; their licenses are in
`THIRD-PARTY-LICENSES.txt` in each release. Not affiliated with Docker, Inc.
