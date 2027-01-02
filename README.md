<p align="center"><img src="docs/logo.png" width="420" alt="BloodFlow: a glowing red valve with liquid running through it"></p>

# BloodFlow

BloodFlow watches folders and sends each file through a flow you draw: convert video to HEVC, drop the languages you don't need, rename, notify, replace. It is one small program with a web page, written in [Blood](https://github.com/anomalyco/blood).

**Early software.** It has been tested on generated files, not on years of real libraries. Blood itself is pre-alpha. Start with copies of a few files.

## What it does

- **Flows** with about 160 steps for video, audio, images, comics, PDFs, files, scripts, notifications, Radarr, Sonarr, Plex, Jellyfin and Emby.
- **Import from FileFlows.** Export your flows there, then choose the .json or .zip files under **Flows > Import**, sub-flows included. Common steps are converted, and the page lists what needs a look. Other steps are replaced by one that stops the flow with an error, so nothing is skipped unnoticed.
- **Your libraries, as you know them from Radarr and Jellyfin.** Films and series show their posters, photos and videos small pictures of themselves. Under each stands its resolution, the languages of sound and subtitles, and where it is on its way: seeding, waiting, converting, done.
- **A new library leaves alone what is there.** Two choices when you make it: convert the files that are in the folder already, and bring in torrents that have finished already. If you convert, you can try three files first. An original can be put back for as long as the trash keeps it.
- **A flow for each kind of file.** Under **File types**, select everything that shares a flow. For example, choose **Books**, **Comics** and **Music and audiobooks** together. Click the extension count to adjust individual formats. Use **+ Add file group** for files that need different processing.
- **One flow, several libraries.** Write `{size}` in a step, and each library fills in its own number. A default in the flow counts where a library gives none. Typing `{` offers the variables there are, and the editor lists where each one is used. It can give other numbers to downloads with a certain qBittorrent tag, such as `4k`.
- **Paths you need not remember.** Wherever a folder or file on the server is asked for, a list opens: click through it, or type the first letters.
- **Careful replacing.** A new file is decoded from start to end, or compared packet by packet if nothing was encoded, before it takes its place. Originals go to a trash folder. If a better release arrives while the old one is being converted, the new one stays and is converted next.
- **Colours are kept.** 10-bit and HDR films stay that way. Films whose colours exist only in Dolby Vision (profile 5) are refused with a clear reason, because converting would spoil them; the step "Only in Dolby Vision" lets a flow pass them by.
- **A sandbox for untrusted files.** FFmpeg and every other program that opens your files sees that file and a work folder, and nothing else: no library, no saved keys, no network. It works in an ordinary container, without extra rights.
- **What an album saved.** Open a torrent with many photos and videos, and under each picture a bar shows how much it shrank, or that it was not converted.
- **Scanned PDFs you can search.** A step reads the pages with Tesseract and lays the text over them, unseen, so that you can select, copy and search it. Every page is compared before and after, and the old PDF stays if anything visible has changed. PDFs that have text already, and signed ones, are left alone. English, French, German, Italian, Portuguese and Spanish are in the image; build it with `--build-arg OCR_LANGUAGES="eng nld"` for others. Handwriting and equations do not come out well.
- **Comics** become CBZ with their pages as they are, or with smaller ones in WebP or JPEG.
- **Libraries with pictures.** Posters or covers, languages as flags, the codec, and a tube of blood that shows how much of each file is left. Home shows only numbers: the files and space of a week or month, and how busy the server is.
- **Torrents.** A library can take the finished downloads of a qBittorrent category. They get clean names as hard links, and keep seeding for as long as you set for their tracker.
- **Delete and move from the page.** Open anything in a library, or choose several with **Select**. **Select all** takes everything that fits your search and filters. **Delete** puts the files in the trash and can take the torrent and its download along. **Move** gives them another folder inside the library, such as a subfolder for big torrents. The hard links stay hard links, the download stays where it is, and the torrent, its undo and your corrections still find them. Nothing is deleted that you were not told about, and nothing moves to another disk.
- **Rename what you like.** A file that you, Sonarr or anything else renames or moves within its library, on the same disk, is still the same file: it is not converted again, its torrent and its undo still find it, and it waits as long as it seeds. It counts as new when it moves to another library, whose flow may be another one, when its date is changed along with its name, or when files swap their names. A second hard link that you or Radarr made waits as well, and stays yours: undoing a torrent never removes it.
- **Missing is not proof.** When torrents vanish from qBittorrent all at once, or the disk of a library is away, nothing is converted because of it. Three failures in a row for the same reason stop that library instead of failing its whole queue, and a full disk makes files wait. Home says what happened and what you can do.
- **Music and books** with covers, artists, authors and narrators. What the files do not say is looked up at MusicBrainz, Audible or Open Library, unless you switch that off. Nothing is written into your files. E-books, comics and audiobooks are one type of library, and each file is looked up and named as what it is. An e-book and an audiobook with the same title and author share one card; you can take them apart, or put others together with **Put with another book**.
- **Series of books and volumes of manga** share one picture, as the episodes of a show do. Open it to see them in order, and to choose, move, delete or convert them there. What belongs together is read from the tags of EPUBs and audiobooks, the `ComicInfo.xml` of a CBZ, names such as `One Piece v01` or `Saga 012`, and folders. For other e-books and audiobooks BloodFlow asks Open Library and Audible, one book at a time, if the library may look things up online. A search for one book's title finds just that book. **Series** on a book's page, or after **Select**, corrects what was wrong. No file is changed.
- **One show in two halves?** When folder names split a series, open the odd half and choose **Put with another show**. It can be taken out again, and no file is changed.
- **Tidying** an existing library of films, series, music or books. See each old and new name, rename them all with one click, and undo any of it. Where a title is not certain, choose the right one from the list. Two copies of a film can both stay, as versions such as `720p`, and what you leave alone stays left alone. What came from a torrent can be tidied while it seeds, because the download keeps its own name. Under **Names look like**, choose the names of Jellyfin, of Plex, or your own.
- **Missing subtitles stand out.** Say which language you want, and films without it are marked. Choose them, and run any flow on just those.
- **Subtitle translation** with a language model of your choice. The result is a new file beside the film, with the original timing.
- **An assistant** that drafts flows from a description, through OpenAI, Anthropic, DeepSeek or a compatible address.
- **On your phone too.** Everything fits a small screen, and a flow shows as a list of steps you can adjust. Open it by an `https` address and choose **Settings > Install as an app** to put it on your home screen.
- **Accounts**, tasks, webhooks and reports, and working hours for the whole server or per library.

A fresh server uses about 14 MB of memory when idle, of which 5 MB is its own and the rest is the program file. FileFlows used about 150 MB on the same machine, measured the same way on 23 December 2026. With 50,000 files in its libraries it uses about 18 MB, and the first scan takes about 5 seconds.

## Torrents

Connect qBittorrent under **Settings > qBittorrent**. Open **qBittorrent** in the library form and choose a category. Expand **Seeding**, **Cleanup** or **How the files are named** to change the defaults. Each category goes to one library. Inside a library, **Subfolders by tag** sends the torrents with a tag to a subfolder, so that one category for all books can keep manga in `manga` and the rest in the folder itself. The first row that fits counts, and a tag never chooses the library. Set the tag before the torrent finishes, because what is linked stays where it is. Any tag can also give a torrent other values, such as another size. What no library takes is listed on the first page. Settings from earlier versions move into libraries by themselves.

- **What was there before** is left alone, unless you choose otherwise. A file in the library that is a hard link to a torrent is recognised, also under another name: it waits until the torrent has seeded, and is not linked twice. Of a film or episode you have in another version, yours stays, and you can keep it, replace it or have both. This goes by title and year or the TMDb number, so only for films and series; music and books are recognised as hard links or by the same name.
- **A folder of its own.** A library cannot be the folder qBittorrent saves a category in, because downloads would be converted while they seed.
- **How long they seed** is set in each library, for all trackers and for single ones that want something else. Without a limit torrents keep seeding, and what came from it is not converted until then.
- **Cleaning up** is one switch in each library, on for new ones. A torrent seeds at least as long as you chose, and longer while that takes no extra space. Once files of it were converted or deleted, and their days in the trash are over, it goes with its download. Until then it seeds on, because removing it would free nothing, and you can still change your mind. What you kept stays in the library: its hard links hold the data.
  - **Deleting only some of its files** counts as well. The others stay in the library when the torrent goes.
  - **Seeding for ever** is for ever: such a torrent only goes when you ask for it.
  - **Files deleted outside BloodFlow,** by Jellyfin, Sonarr, a file manager or anything else, count when you switch that on too. BloodFlow cannot see who did it, and a file that moved to a disk it does not know looks deleted. So it waits an hour, goes on seeding for as long as the trash keeps things, and asks when it is not certain: when three or more titles go within a day, when the data has another name, or when another video is in the folder.
  - **You are asked on Home** before files go that never were in the library, also when they were chosen in qBittorrent later, and before anything would be gone for good because the trash cannot take it.
  - **Keep it** on the page of a torrent, or the tag `bf-keep` in qBittorrent, keeps one for good. The tag `bf-now` converts its files early, without leaving its tracker early.
  - Torrents that use the same files go together, when all of them may. A torrent that is stopped in qBittorrent gains no seeding time, and is named on Home. A second qBittorrent cannot be seen from here.
  - Libraries from before keep their settings until you switch this on. The form says first how many torrents would go.
- **Books, audiobooks and other downloads** get a library as well, without a flow if they should stay as they are. Books and audiobooks can go to one library: give it both categories.
- **The library's folder must be on the same filesystem as the downloads**, or hard links cannot work.
- **Names.** Films and series are looked up on TMDb, which needs a free key. Music and books are named by what their files say, or by MusicBrainz, Audible (not an official address, so it may stop working) and Open Library, which need none. Everything else keeps the name of its download, or is sorted by a pattern of yours, under **How the files are named**, where you choose **Use the name of the download**: with the pattern `{author} - {title} ({year})*` and the name `{author}/{title} ({year})/{path}`, the track `01.mp3` in `Frank Herbert - Dune (1965) [MP3]` becomes `Frank Herbert/Dune (1965)/01.mp3`. A name that fits none of your patterns waits for you.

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

- **Originals stay in the trash for two days**, or as long as you set under **Settings > Trash**. Servers set up before this was the default keep them until you set a number. Give `/data` enough room for it and for the file being encoded.
- **Keep the image fresh.** FFmpeg gets security fixes every few weeks, and a running container keeps the version it was made with. The image is rebuilt every week, so pull it now and then. BloodFlow tells you when its image is more than five weeks old.
- **The sandbox has limits.** Encoding on a graphics card still talks to its driver, which is part of the host. Your own scripts and "Run a program" steps run outside the sandbox, with the rights of the container; put `bf-box -r "$BF_FILE" -w "$BF_TEMP" --` before a program to use it there too.
- **A custom filter or option that uses another file**, such as a colour table, has to name it in the step's list of files.
- **Files you delete** stay in the list for a month, in case a disk was only away. After that BloodFlow forgets them and removes their logs; what they saved still counts in the reports.
- **Files with a line break in their name** are left alone.
- **Use HTTPS**, through a reverse proxy, if others share your network. Passwords are readable otherwise.
- **Keep `/data` private.** Keys for other services are stored there unencrypted.
- **Backups:** BloodFlow makes none of its database by itself. Have snapshots taken of the dataset or folder of `/data`, such as with a periodic snapshot task on TrueNAS. To go back, stop BloodFlow and restore the whole folder, because `bloodflow.db` and `bloodflow.db-wal` belong together. **Settings > Backup** saves what you set up to one file, to move to another server. Versions before made daily copies in `backups`; you can delete that folder.
- **When the disk of `/data` is full**, BloodFlow can lose the connection to its database. It then ends by itself after half a minute, and Docker starts it again until there is room, because the compose file says `restart: unless-stopped`. Keep that line if you write your own. Conversions that were running begin again; one that finished in that half minute is converted a second time.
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
