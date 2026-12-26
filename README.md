<p align="center"><img src="docs/logo.png" width="420" alt="BloodFlow: a glowing red valve with liquid running through it"></p>

# BloodFlow

BloodFlow watches folders and sends each file through a flow you draw: convert video to HEVC, drop the languages you don't need, rename, notify, replace. It is one small program with a web page, written in [Blood](https://github.com/anomalyco/blood).

**Early software.** It has been tested on generated files, not on years of real libraries. Blood itself is pre-alpha. Start with copies of a few files.

## What it does

- **Flows** with about 160 steps for video, audio, images, comics, PDFs, files, scripts, notifications, Radarr, Sonarr, Plex, Jellyfin and Emby.
- **Import from FileFlows.** Export your flows there, then choose the .json or .zip files under **Automation > Flows > Import**, sub-flows included. Common steps are converted, and the page lists what needs a look. Other steps are replaced by one that stops the flow with an error, so nothing is skipped unnoticed.
- **Old files or only new ones.** For each library you choose whether what is already there is converted too. You can change your mind later.
- **One flow, several libraries.** Write `{size}` in a step, and each library fills in its own number. A default in the flow counts where a library gives none. Typing `{` offers the variables there are, and the editor lists where each one is used. It can give other numbers to downloads with a certain qBittorrent category or tag, such as `4k`.
- **Paths you need not remember.** Wherever a folder or file on the server is asked for, a list opens: click through it, or type the first letters.
- **Careful replacing.** A new file is decoded from start to end, or compared packet by packet if nothing was encoded, before it takes its place. Originals go to a trash folder.
- **Colours are kept.** 10-bit and HDR films stay that way. Films whose colours exist only in Dolby Vision (profile 5) are refused with a clear reason, because converting would spoil them; the step "Only in Dolby Vision" lets a flow pass them by.
- **A sandbox for untrusted files.** FFmpeg and every other program that opens your files sees that file and a work folder, and nothing else: no library, no saved keys, no network. It works in an ordinary container, without extra rights.
- **Torrents.** Finished downloads from qBittorrent get clean names in your library as hard links, and keep seeding. Rules per tracker, category or tag decide how long.
- **Tidying** an existing library, always with a preview, and with undo.
- **A list of your films** with their resolution and the languages of sound and subtitles. Find the ones without the subtitles you want, and run any flow on just those.
- **Subtitle translation** with a language model of your choice. The result is a new file beside the film, with the original timing.
- **An assistant** that drafts flows from a description, through OpenAI, Anthropic, DeepSeek or a compatible address.
- **On your phone too.** Everything fits a small screen, and a flow shows as a list of steps you can adjust. Open it by an `https` address and choose **Settings > Install as an app** to put it on your home screen.
- **Accounts**, tasks, webhooks and reports, and working hours for the whole server or per library.

A fresh server uses about 14 MB of memory when idle, of which 5 MB is its own and the rest is the program file. FileFlows used about 150 MB on the same machine, measured the same way on 23 December 2026. With 50,000 files in its libraries it uses about 18 MB, and the first scan takes about 5 seconds.

## Custom torrent destinations

Under **Torrents > Settings > Destinations**, add a destination for each group of downloads. Existing movie and TV folders carry over. The first matching category or tag wins, so put specific destinations above broader ones. Unmatched torrents stay in qBittorrent.

For example, create **Audiobooks**, enter the tag `audiobooks` and deliver to another folder, such as `/media/library/audiobooks`, which has to exist. Films and series are delivered to one of your libraries instead, whose flow then runs on them. The folder must be on the same filesystem as the downloads for hard links to work. Choose **Use the name of the download**. This works without TMDb.

- To keep each download together with its subfolders, leave the input patterns blank and use `{torrent}/{path}`.
- To sort by author, try the input pattern `{author} - {title} ({year})*` and the output `{author}/{title} ({year})/{path}`. A track called `01.mp3` in `Frank Herbert - Dune (1965) [MP3]` becomes `Frank Herbert/Dune (1965)/01.mp3`. Use **Try it on a name** to preview the result. A name that matches none of your patterns waits for review.
- To limit files, enter extensions such as `mp3,m4b,jpg`. Leave this blank to include all non-hidden files. You can define your own fields such as `{publisher}` or `{volume}` in the input pattern and reuse them in the output.

## Install on TrueNAS or with Docker

The image is `ghcr.io/turdutra/bloodflow:latest`, for 64-bit Intel and AMD processors from about 2013 on.

Copy [deploy/compose.yaml](deploy/compose.yaml) and edit it: your time zone, your media folder and the user that owns it. Start it with `docker compose up -d`, or on TrueNAS 24.10 or newer: open **Apps > Discover Apps**, choose **Install via YAML** in the ⋮ menu beside **Custom App**, and paste the file there.

To build it yourself, use `docker build --pull --no-cache -t bloodflow .` Without those two options Docker may reuse an old FFmpeg.

Open `http://your-server:19200` and create your admin account. Do that soon: until then, anyone on your network could. The page offers it for an hour after a start, and only by IP address, by a local name, or by the domain in `BF_URL`; restart BloodFlow to get another hour.

**Mount the folder that holds both downloads and library once**, not as two mounts. Hard links cannot cross mounts, even within one dataset.

**NVIDIA:** install the drivers on the host, and uncomment the GPU lines in the file.

## Settings

| Variable | Meaning | Default |
|---|---|---|
| `BF_DATA` | Database, logs, trash and temporary files | `/data` |
| `BF_URL` | The address you open it by, if that is a domain, such as `https://films.example.org` behind a reverse proxy. Without it, the first account can only be made by IP address or a local name | none |
| `BF_HOST` | `127.0.0.1`, or `0.0.0.0` to open it to the network | `127.0.0.1`, in the image `0.0.0.0` |
| `BF_PORT` | Port of the web page | `19200` |
| `BF_PASSWORD` | Not needed normally: full access without an account, for example after losing your password. At least 10 characters | none |
| `BF_PASSWORD_FILE` | A file that holds it instead, so that your scripts cannot read it | none |
| `BF_SANDBOX` | `off` runs programs without the sandbox | on |
| `BF_PARSER_MB` | Most memory for one such program, in MB | no limit |
| `BF_BOX_SEE` | More folders with programs the sandbox may use, separated by colons | none |
| `BF_TEMP`, `BF_TRASH` | Other places for the work folder and the trash. In a hidden folder beside the library, a finished film is moved instead of copied. Files already in the old trash are not cleaned up after a change | in `BF_DATA` |
| `BF_WORKERS` | Files processed at once | `1` |
| `BF_GPU_JOBS`, `BF_CPU_JOBS` | Video encodes at once on the graphics card, and on the processor. Other files wait their turn | no limit |

Lost your password? Set `BF_PASSWORD`, restart, log in with any name, give your account a new password under **Users**, and take it out again.

## Good to know

- **The trash grows** until you set a number of days under Settings. Give `/data` enough room for it and for the file being encoded.
- **Keep the image fresh.** FFmpeg gets security fixes every few weeks, and a running container keeps the version it was made with. The image is rebuilt every week, so pull it now and then. BloodFlow tells you when its image is more than five weeks old.
- **The sandbox has limits.** Encoding on a graphics card still talks to its driver, which is part of the host. Your own scripts and "Run a program" steps run outside the sandbox, with the rights of the container; put `bf-box -r "$BF_FILE" -w "$BF_TEMP" --` before a program to use it there too.
- **A custom filter or option that uses another file**, such as a colour table, has to name it in the step's list of files.
- **Files you delete** stay in the list for a month, in case a disk was only away. After that BloodFlow forgets them and removes their logs; what they saved still counts in the reports.
- **Files with a line break in their name** are left alone.
- **Use HTTPS**, through a reverse proxy, if others share your network. Passwords are readable otherwise.
- **Keep `/data` private.** Keys for other services are stored there unencrypted.
- **Backups:** BloodFlow copies its database once a day to `backups` in its data folder and keeps seven. To go back to one, stop BloodFlow, remove `bloodflow.db-wal`, and put the copy in place of `bloodflow.db`. Settings can also save everything you set up to one file, to move to another server.
- **On ZFS**, replacing a file right after an encode can pause for some seconds. It is waiting for the pool.
- **The image has no Node.js**, so scripts can use `sh`, `bash` and `python3`.

## Not tested yet

Everything has a test, but some of it only against stand-ins or not at all:

- qBittorrent, TMDb, TVmaze, Radarr, Sonarr, Plex, Jellyfin, Emby, mail servers, Nextcloud and the language models were played by small test programs. The real ones may differ.
- Intel encoding, removing Dolby Vision, RAR files and Calibre were not tried. AMD encoding is not built.
- It has not run on a real library for any length of time.

If something breaks, please open an issue with the file's log, which you can read under **Files**. For a security problem, use **Security > Report a vulnerability** instead.

## Work on it

```sh
tools/install-blood.sh                             # Blood itself; needs curl, clang and lld
tools/test.sh                                      # builds the sandbox, then runs all tests
blood build bloodflow.main -o build/bloodflow
PATH=$PWD/build:$PATH BF_DATA=/tmp/bloodflow bloodflow
```

After changing `ui/index.html`, run `tools/embed-ui.sh`. [tools/browser](tools/browser) walks through the pages in a real browser, and [tools/bench.py](tools/bench.py) measures speed and memory on generated files.

A new step that starts a program on somebody's file has to use `ffmpeg(.., r.place())`, `run_boxed` or `boxed_text` from [src/sandbox.blood](src/sandbox.blood), so that it runs in the sandbox.

## License

[MIT](LICENSE)
