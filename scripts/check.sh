#!/usr/bin/env bash
# Every automatic check for Unchained that needs no game files and no Windows.
#
#   scripts/check.sh          exit status 0: everything passed; 1: something failed (listed at the end)
#
# Runs from a fresh clone on Linux and macOS (bash 3.2 and BSD tools are enough), needs no network, opens no
# window and makes no sound. Everything it writes goes to a temporary folder or to git-ignored build folders.
# What a machine can't judge here is named on the last line, NOT CHECKED HERE.
set -u
cd "$(dirname "$0")/.." || exit 1
export PYTHONDONTWRITEBYTECODE=1 LC_ALL=C.UTF-8
[ "$(uname)" = Darwin ] && export LC_ALL=en_US.UTF-8

TMP=$(mktemp -d "${TMPDIR:-/tmp}/check.XXXXXX") || exit 1
trap 'rm -rf "$TMP"' EXIT
failed=""
unchecked=""
nl='
'

# later NAME: puts it on the NOT CHECKED HERE line
later() { [ -z "$1" ] || unchecked="${unchecked:+$unchecked; }$1"; }

# check NAME COMMAND...: runs it, prints ok or FAIL with its output, and goes on either way.
# A line "NOTCHECKED: something" in the output puts that on the NOT CHECKED HERE line.
check() {
    name=$1
    shift
    if "$@" >"$TMP/out" 2>&1; then
        echo "ok    $name"
    else
        echo "FAIL  $name"
        grep -v '^NOTCHECKED: ' "$TMP/out" | tail -n 40 | sed 's/^/        /'
        failed="$failed$nl  - $name"
    fi
    while IFS= read -r line; do later "$line"; done <<LINES
$(sed -n 's/^NOTCHECKED: //p' "$TMP/out")
LINES
}

# Python: 3.11 or newer if there is one (it reads TOML), else what python3 is.
PY=""
for p in python3 python3.14 python3.13 python3.12 python3.11; do
    if command -v "$p" >/dev/null 2>&1 && "$p" -c 'import sys; sys.exit(sys.version_info < (3, 11))' 2>/dev/null; then
        PY=$p
        break
    fi
done
[ -n "$PY" ] || PY=python3
for tool in git "$PY"; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "FAIL  $tool is not installed, and every check here needs it"
        exit 1
    fi
done

cat >"$TMP/checks.py" <<'PYTHON'
import json, os, re, shutil, signal, socket, subprocess, sys

problems = []


def bad(message):
    problems.append(message)


def notchecked(what):
    print("NOTCHECKED: " + what)


def git(*args):
    return subprocess.run(["git"] + list(args), stdout=subprocess.PIPE, check=True).stdout


def tracked(*endings):
    """Files git tracks here (submodules are their own repositories), by ending."""
    names = [n.decode("utf-8", "surrogateescape") for n in git("ls-files", "-z").split(b"\0") if n]
    return [n for n in names if os.path.isfile(n) and (not endings or n.lower().endswith(endings))]


def read(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        return f.read()


def raw(path):
    with open(path, "rb") as f:
        return f.read()


def is_text(data):
    return b"\0" not in data[:8000]


# ---- leftovers and personal data

def conflicts():
    """No merge conflict markers in any text file."""
    marker = re.compile(rb"^(<{7}|>{7}|\|{7}) ", re.M)
    for name in tracked():
        data = raw(name)
        if is_text(data):
            for m in marker.finditer(data):
                bad("%s:%d: conflict marker" % (name, data.count(b"\n", 0, m.start()) + 1))


HOME_PATH = re.compile(rb"(?<![\w.~}])(?:/home/|/Users/|[A-Za-z]:\\{1,2}Users\\{1,2})([A-Za-z0-9][\w.-]*)")
NOBODY = {b"runner", b"runneradmin", b"user", b"username", b"you", b"yourname", b"name", b"me", b"public", b"shared"}
MAILBOX = re.compile(rb"[\w.+-]+@(?:gmail|googlemail|outlook|hotmail|live|yahoo|icloud|me|proton|protonmail|pm|gmx)\.\w+", re.I)
TAILNET = re.compile(rb"[\w-]+\.ts\.net\b")
LICENCE = re.compile(r"(OFL|LICEN[SC]E|NOTICE|COPYING|AUTHORS|CREDITS)", re.I)  # other people's, published by them
NOREPLY = re.compile(r"(@users\.noreply\.github\.com|^noreply@(github|anthropic)\.com)$")


def machine_name():
    host = socket.gethostname().split(".")[0]
    common = {"localhost", "ubuntu", "debian", "fedora", "archlinux", "macbook", "desktop", "laptop", "raspberrypi"}
    return re.compile(rb"(?<![\w-])" + re.escape(host.encode()) + rb"(?![\w-])", re.I) \
        if len(host) > 5 and host.lower() not in common and not host.startswith(("runner", "fv-az")) else None


HOST = machine_name()


def personal(data, text=True, licence=False):
    """What in these bytes says who or where somebody is. The finding itself is never printed whole."""
    found = []
    for m in HOME_PATH.finditer(data):
        if m.group(1).lower() not in NOBODY:
            found.append((m.start(), "a home folder path"))
    if text:
        found += [(m.start(), "a tailnet name") for m in TAILNET.finditer(data)]
        if not licence:
            found += [(m.start(), "a private e-mail address") for m in MAILBOX.finditer(data)]
        if HOST:
            found += [(m.start(), "this computer's name") for m in HOST.finditer(data)]
    return found


def exif(data):
    """Tags in a JPEG's or PNG's EXIF block that name a place, a person or a device."""
    at = -1
    if data[:2] == b"\xff\xd8":
        at = data.find(b"Exif\0\0", 0, 200000)
        at = at + 6 if at >= 0 else -1
    elif data[:8] == b"\x89PNG\r\n\x1a\n":
        at = data.find(b"eXIf")
        at = at + 4 if at >= 0 else -1
    if at < 0 or data[at:at + 2] not in (b"II", b"MM"):
        return []
    order = "little" if data[at:at + 2] == b"II" else "big"
    ifd = at + int.from_bytes(data[at + 4:at + 8], order)
    count = int.from_bytes(data[ifd:ifd + 2], order)
    names = {0x8825: "GPS position", 0x010F: "camera maker", 0x0110: "camera model", 0x013B: "artist",
             0x013C: "computer name"}
    tags = [int.from_bytes(data[ifd + 2 + 12 * i:ifd + 4 + 12 * i], order) for i in range(min(count, 200))]
    return [names[t] for t in tags if t in names]


def private():
    """No home folders, machine names, private addresses or photo metadata in any tracked file."""
    for name in tracked():
        data = raw(name)
        text = is_text(data)
        for at, what in personal(data, text, bool(LICENCE.search(name))):
            bad("%s%s: %s" % (name, ":%d" % (data.count(b"\n", 0, at) + 1) if text else "", what))
        for what in exif(data):
            bad("%s: picture metadata: %s" % (name, what))


def commits():
    """Commits GitHub doesn't have yet: noreply addresses only, and nothing personal in messages or added lines
    (a line added and taken out again would still be published)."""
    new = ["HEAD", "--not", "--remotes"]
    for line in git("log", "--format=%h %ae %ce", *new).decode("utf-8", "replace").splitlines():
        commit, author, committer = (line.split(" ") + ["", ""])[:3]
        if not NOREPLY.search(author) or not NOREPLY.search(committer):
            bad("commit %s: author or committer is not a GitHub noreply address" % commit)
    commit = "?"
    name = ""
    for line in git("log", "-p", "--no-color", "--no-ext-diff", "--format=commit %h%n%B", *new).split(b"\n"):
        if re.match(rb"commit [0-9a-f]{7,}$", line):
            commit, name = line[7:].decode(), "message"
        elif line.startswith(b"+++ "):
            name = line[6:].decode("utf-8", "replace")
        elif name == "message" or line.startswith(b"+"):
            for _, what in personal(line, True, bool(LICENCE.search(name))):
                bad("commit %s, %s: %s" % (commit, name, what))


# ---- files that must parse

def data_files():
    """Every JSON, TOML and YAML file parses."""
    for name in tracked(".json"):
        try:
            with open(name, encoding="utf-8-sig") as f:
                json.load(f)
        except ValueError as e:
            bad("%s: %s" % (name, e))
    toml = tracked(".toml")
    if toml:
        try:
            import tomllib
        except ImportError:
            notchecked("whether the TOML files parse (needs Python 3.11 or newer)")
        else:
            for name in toml:
                try:
                    tomllib.loads(raw(name).decode("utf-8"))
                except ValueError as e:
                    bad("%s: %s" % (name, e))
    yml = tracked(".yml", ".yaml")
    if yml:
        try:
            import yaml
        except ImportError:
            if not shutil.which("ruby"):
                notchecked("whether the YAML files parse (needs PyYAML or Ruby)")
                return
            for name in yml:
                r = subprocess.run(["ruby", "-ryaml", "-e", "YAML.parse_file(ARGV[0]) or exit 1", name],
                                   stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
                if r.returncode:
                    bad("%s: %s" % (name, r.stdout.decode("utf-8", "replace").strip()[-200:]))
        else:
            for name in yml:
                try:
                    yaml.safe_load(read(name))
                except yaml.YAMLError as e:
                    bad("%s: %s" % (name, str(e).replace("\n", " ")))


def scripts():
    """Shell scripts parse with the shell they ask for, Python files compile."""
    for name in tracked():
        first = raw(name)[:80].split(b"\n")[0]
        shell = None
        if first.startswith(b"#!"):
            shell = "bash" if b"bash" in first else "sh" if re.search(rb"\bsh\b", first) else None
        elif name.endswith(".sh"):
            shell = "bash"
        if shell:
            r = subprocess.run([shell, "-n", name], stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            if r.returncode:
                bad(r.stdout.decode("utf-8", "replace").strip())
    for name in tracked(".py"):
        try:
            import warnings
            with warnings.catch_warnings():
                warnings.simplefilter("ignore")
                compile(raw(name), name, "exec")
        except (SyntaxError, ValueError) as e:
            bad("%s:%s: %s" % (name, getattr(e, "lineno", "?"), e))
    ps1 = tracked(".ps1")
    if ps1 and not shutil.which("pwsh"):
        notchecked("PowerShell syntax of " + ", ".join(ps1))
    elif ps1:
        for name in ps1:
            code = ("$e=$null; [void][System.Management.Automation.Language.Parser]::ParseFile("
                    "(Resolve-Path '%s'),[ref]$null,[ref]$e); $e | %% { $_.ToString() }; exit $e.Count" % name)
            r = subprocess.run(["pwsh", "-NoProfile", "-Command", code], stdout=subprocess.PIPE)
            if r.returncode:
                bad("%s: %s" % (name, r.stdout.decode("utf-8", "replace").strip()))


# ---- links

VOID = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "source", "track", "wbr"}
OPTIONAL = {"p", "li", "dt", "dd", "tr", "td", "th", "thead", "tbody", "tfoot", "option", "colgroup"}


def parse_html(text, whole=True):
    """(links, ids, problems) of a page; whole=False for HTML inside Markdown."""
    from html.parser import HTMLParser
    links, ids, wrong, open_tags = [], [], [], []

    class Page(HTMLParser):
        def handle_starttag(self, tag, attrs):
            line = self.getpos()[0]
            for key, value in attrs:
                if key in ("id",) or (tag == "a" and key == "name"):
                    if value in ids:
                        wrong.append((line, 'id "%s" is used twice' % value))
                    ids.append(value)
                elif key in ("href", "src", "poster") and value is not None:
                    links.append((line, value))
                elif key == "srcset" and value:
                    links.extend((line, part.split()[0]) for part in value.split(",") if part.split())
                elif key == "content" and value and re.match(r"https?://\S+$", value):
                    links.append((line, value))
            if tag not in VOID and tag not in OPTIONAL:
                open_tags.append((tag, line))

        def handle_startendtag(self, tag, attrs):
            depth = len(open_tags)
            self.handle_starttag(tag, attrs)
            del open_tags[depth:]  # <path/> and the like close themselves

        def handle_endtag(self, tag):
            if tag in VOID or tag in OPTIONAL:
                return
            if open_tags and open_tags[-1][0] == tag:
                open_tags.pop()
            else:
                wrong.append((self.getpos()[0], "</%s> closes nothing that is open%s" % (
                    tag, " (<%s> from line %d is)" % open_tags[-1] if open_tags else "")))

    page = Page()
    page.feed(text)
    page.close()
    if whole:
        wrong += [(line, "<%s> is never closed" % tag) for tag, line in open_tags]
    return links, ids, wrong if whole else []


def blank(m):
    return re.sub(r"[^\n]", " ", m.group())


def markdown(text):
    """(links, anchors) of a Markdown file, code left out, headings as GitHub names them."""
    body = re.sub(r"^( {0,3})(```+|~~~+).*?^\s*\2[^\n]*$", blank, text, flags=re.M | re.S)
    plain = re.sub(r"(`+)(?!`).+?(?<!`)\1(?!`)", blank, body)
    links = [(plain.count("\n", 0, m.start()) + 1, m.group(1).strip("<>"))
             for m in re.finditer(r"\]\(\s*(<[^>]*>|[^\s()]*(?:\([^\s()]*\)[^\s()]*)*)(?:\s+[\"'][^)]*)?\s*\)", plain)]
    links += [(plain.count("\n", 0, m.start()) + 1, m.group(1))
              for m in re.finditer(r"^ {0,3}\[[^\]^]+\]:\s+(\S+)", plain, re.M)]
    more, ids, _ = parse_html(plain, whole=False)
    anchors, seen = set(ids), {}
    for m in re.finditer(r"^ {0,3}#{1,6}\s+(.+?)\s*#*\s*$", body, re.M):
        title = re.sub(r"!?\[([^\]]*)\]\([^)]*\)", r"\1", m.group(1))
        title = re.sub(r"<[^>]+>", "", title).replace("`", "").replace("*", "")
        slug = re.sub(r"[^\w\- ]", "", title.strip().lower()).replace(" ", "-")
        n = seen.get(slug, 0)
        seen[slug] = n + 1
        anchors.add(slug if n == 0 else "%s-%d" % (slug, n))
    return links + more, anchors


def anchors_of(path):
    text = read(path)
    return markdown(text)[1] if path.endswith(".md") else set(parse_html(text)[1])


def link_check(repo, site):
    """Links inside the project, in every .md and .html file: the file is in git and the #heading is there. Links to
    this repository on GitHub and to its own site count as inside. site: the folder GitHub Pages serves."""
    from urllib.parse import unquote
    files = set(tracked())
    folders = {os.path.dirname(f) for f in files}
    for f in list(folders):
        while f:
            folders.add(f)
            f = os.path.dirname(f)
    submodules = [line.split("\t")[1] for line in git("ls-files", "-s").decode().splitlines() if line[:6] == "160000"]
    here = "https://github.com/devall96/%s" % repo
    pages = "https://devall96.github.io/" + ("" if repo.endswith(".github.io") else repo + "/")
    other_pages = repo.endswith(".github.io")
    for name in tracked(".md", ".html"):
        text = read(name)
        if name.endswith(".md"):
            links = markdown(text)[0]
        else:
            links, _, wrong = parse_html(text)
            for line, what in wrong:
                bad("%s:%d: %s" % (name, line, what))
        for line, link in links:
            target, _, anchor = link.partition("#")
            target = unquote(target.split("?")[0])
            base = os.path.dirname(name)
            if target.lower().startswith(here.lower()) and target[len(here):len(here) + 1] in ("", "/"):
                m = re.match(r"/(?:blob|tree|raw)/(?:main|HEAD)/(.*)$", target[len(here):])
                if m:
                    target, base = m.group(1), ""
                elif target[len(here):] in ("", "/") and anchor not in ("", "readme"):  # GitHub's own id
                    target, base = "README.md", ""
                else:
                    continue
            elif target.startswith(pages) or target == pages[:-1]:
                target, base = target[len(pages):] or "index.html", site
                if other_pages and "/" in target and target.split("/")[0] not in folders:
                    continue  # another project's own site
            elif re.match(r"[a-zA-Z][a-zA-Z0-9+.-]*:|//", target) or "${" in link:
                continue
            path = os.path.normpath(os.path.join(base, target)) if target else name
            if path == ".":
                path = "index.html" if name.endswith(".html") else ""
            if path in folders and name.endswith(".html"):
                path = os.path.join(path, "index.html")
            if any(path == s or path.startswith(s + "/") for s in submodules) or (path == "" or path in folders):
                continue
            if path not in files:
                bad("%s:%d: %s is not in the repository" % (name, line, link))
            elif anchor and path.endswith((".md", ".html")) and anchor not in anchors_of(path):
                bad("%s:%d: %s has no heading or id #%s" % (name, line, path, anchor))


# ---- running things

def run_limited(seconds, command):
    """Runs a command with a time limit (macOS has no timeout command) and hands on its exit status."""
    p = subprocess.Popen(command, start_new_session=True, stdin=subprocess.DEVNULL)
    try:
        return p.wait(timeout=float(seconds))
    except subprocess.TimeoutExpired:
        os.killpg(p.pid, signal.SIGKILL)
        p.wait()
        print("stopped: still running after %s seconds" % seconds)
        return 124


# ---- this project

def game_files():
    """Nothing of the game is in the repository (the same rule as release.yml's first step)."""
    for name in git("ls-files", "-z").decode("utf-8", "replace").split("\0"):
        if re.search(r"\.(iso|xiso|xbe)$|(^|/)(assets|generated)/", name, re.I):
            bad(name + ": a game file or generated game code")


def versions():
    """version.h's version has release notes, and the README's and the website's downloads are that version, or, while
    a new version is being made and isn't tagged yet, the one before."""
    version = re.search(r'kUnchainedVersion = "([^"]+)"', read("src/common/version.h")).group(1)
    if not os.path.isfile("docs/release-notes-%s.md" % version):
        bad("version.h says %s, but docs/release-notes-%s.md is missing" % (version, version))
    download = re.compile(r"[Uu]nchained-([0-9]+(?:\.[0-9]+)+)-(?:Windows|Linux|macos)")
    for name in tracked(".md"):
        m = re.match(r"docs/release-notes-([0-9.]+)\.md$", name)
        if m and set(download.findall(read(name))) - {m.group(1)}:
            bad("%s names downloads of another version" % name)
    shown = {}
    for name, pattern, least in (("README.md", r"\*\*Early: version ([0-9.]+[0-9])", 1), ("README.md", download, 5),
                                 ("docs/index.html", r"nbsp; RELEASE ([0-9.]+[0-9])", 1), ("docs/index.html", download, 6)):
        found = re.findall(pattern, read(name))
        if len(found) < least:
            bad("%s: found %d version mentions where there were %d; if the text changed, update this check" % (
                name, len(found), least))
        for v in found:
            shown.setdefault(v, set()).add(name)
    if len(shown) > 1:
        bad("the README and the website mix versions: " + "; ".join(
            "%s in %s" % (v, " and ".join(sorted(n))) for v, n in sorted(shown.items())))
    elif shown and version not in shown:
        old = list(shown)[0]
        if git("tag", "--list", "v" + version).strip():
            bad("the README and the website still offer %s, but v%s is tagged" % (old, version))
        else:
            notchecked("the README and the website still offer %s while the code is %s: right only until %s is "
                       "released" % (old, version, version))
        version = old
    # The bug form names no version of its own, which would go stale: the player types it, and has to.
    form = read(".github/ISSUE_TEMPLATE/bug_report.yml")
    field = [f for f in re.split(r"(?m)^  - type: ", form) if re.search(r"(?m)^    id: version$", f)]
    if len(field) != 1 or not field[0].startswith("input") or not re.search(r"(?m)^      required: true$", field[0]):
        bad(".github/ISSUE_TEMPLATE/bug_report.yml: the version must be one required text field")
    for number in re.findall(r"\b[0-9]+\.[0-9]+\.[0-9]+[\w.-]*", form):
        bad(".github/ISSUE_TEMPLATE/bug_report.yml names version %s, which goes stale" % number)


def fix_byte():
    """The disc-image fix is the same byte in release.h, build.bat and make_metadata.py."""
    header = re.search(r"kXisoMediaPatch\{0x([0-9A-Fa-f]+), 0x([0-9A-Fa-f]+), 0x([0-9A-Fa-f]+)", read("src/common/release.h"))
    tool = re.search(r"XISO_PATCH = \(0x([0-9A-Fa-f]+), 0x([0-9A-Fa-f]+), 0x([0-9A-Fa-f]+)\)", read("tools/metadata/make_metadata.py"))
    batch = re.search(r"file offset 0x([0-9A-Fa-f]+) is ([0-9A-Fa-f]{2}), retail has ([0-9A-Fa-f]{2})", read("build.bat"))
    if not header or not tool or not batch or len({m.groups() for m in (header, tool, batch)}) != 1:
        bad("release.h, make_metadata.py and build.bat don't name the same byte: %s" % [
            m.groups() if m else None for m in (header, tool, batch)])


def symbols():
    """metadata/game was written from this config/game.toml: the same names at the same addresses. What the game
    doesn't have is 0 in the one and a number from 0xFFFF0000 up in the other."""
    section = read("config/game.toml").split("[symbols]", 1)[1]
    config = {m.group(1): int(m.group(2), 0) for m in re.finditer(r"^(\w+)\s*=\s*(0x[0-9A-Fa-f]+|0)\b", section, re.M)}
    built = {m.group(1): int(m.group(2), 16) for m in re.finditer(
        r"^#define SYM_(\w+) ([0-9A-F]{8})$", read("metadata/game/image_symbols.h"), re.M)}
    built = {name: at if at < 0xFFFF0000 else 0 for name, at in built.items()}
    if len(config) < 200 or len(built) < 200:
        bad("found %d symbols in config/game.toml and %d in image_symbols.h; expected over 200" % (len(config), len(built)))
    for name in sorted(set(config) | set(built)):
        if config.get(name, 0) != built.get(name, 0):
            bad("%s is 0x%X in config/game.toml and 0x%X in metadata/game: run tools/metadata/make_metadata.py" % (
                name, config.get(name, 0), built.get(name, 0)))


def scenarios():
    """The play tests: scenarios.toml has what run_tests.py reads, and the recorded runs are readable."""
    try:
        import tomllib
    except ImportError:
        return  # data_files says so
    data = tomllib.loads(read("tools/tests/scenarios.toml"))
    step = re.compile(r"\d+(\.\d+)?:[a-z0-9_]+[+-]?(:\d+)?$")
    for name, s in data["scenario"].items():
        for part in str(s.get("input", "")).split(","):
            if part and not step.match(part):
                bad('scenario %s: "%s" is not a time:button step' % (name, part))
        if len(s.get("reference_at", [])) > len(s.get("capture_at", [])):
            bad("scenario %s: more reference moments than captures" % name)


def tests_whole():
    """No check in the unit test is commented out."""
    for n, line in enumerate(read("tools/tests/xbe_fixes_test.cpp").splitlines(), 1):
        if re.match(r"\s*//\s*Check\(", line):
            bad("tools/tests/xbe_fixes_test.cpp:%d: a check is commented out" % n)


def submodules():
    """A submodule that is checked out is at the commit this repository pins."""
    for line in git("submodule", "status").decode().splitlines():
        if line[0] in "+U":
            bad("%s is not at the pinned commit: commit the new pin, or run git submodule update" % line.split()[1])


def compiles(compiler):
    """Each source file that needs no downloaded library compiles (syntax and types, nothing is linked)."""
    from concurrent.futures import ThreadPoolExecutor
    flags = ["-std=c++20", "-fsyntax-only", "-w", "-Isdk/runtime", "-Isrc", "-Imetadata/game"]

    def one(name):
        r = subprocess.run([compiler] + flags + [name], stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        return name, r.returncode, r.stdout.decode("utf-8", "replace")

    left_out = []
    names = [n for n in tracked(".cpp") if n.startswith("src/")]
    with ThreadPoolExecutor(max(1, (os.cpu_count() or 2) // 2)) as pool:
        for name, status, output in pool.map(one, names):
            if status and re.search(r"fatal error: '?(SDL3/|toml\+\+/|imgui|imstb_)", output):
                left_out.append(name)  # the full build downloads these
            elif status:
                bad("\n".join(line for line in output.splitlines() if "error" in line)[:600] or name + ": " + output[:300])
    if len(left_out) == len(names):
        bad("not one source file could be compiled")
    if left_out:
        notchecked("whether %s compile (they need SDL3, Dear ImGui or toml++, which the full build downloads)" % ", ".join(left_out))


if __name__ == "__main__":
    what = sys.argv[1]
    if what == "limit":
        sys.exit(run_limited(sys.argv[2], sys.argv[3:]))
    globals()[what](*sys.argv[2:])
    for p in problems:
        print(p)
    sys.exit(1 if problems else 0)
PYTHON
py() { "$PY" "$TMP/checks.py" "$@"; }

# ---- the checks
check "no conflict markers" py conflicts
check "no personal data or photo metadata in the files" py private
check "commits not on GitHub yet: noreply address, nothing personal" py commits
check "JSON, TOML and YAML files parse" py data_files
check "shell scripts and Python tools have no syntax errors" py scripts
check "links and pictures in the documents and on the website exist" py link_check Unchained docs
# The next two are the first job of .github/workflows/release.yml.
check "nothing of the game is in the repository" py game_files
check "metadata/game holds metadata only (tools/metadata/check_metadata.py)" \
    "$PY" tools/metadata/check_metadata.py metadata/game
check "metadata/game matches config/game.toml" py symbols
check "version: version.h, notes, README, website and bug form agree" py versions
check "the disc-image fix is the same byte everywhere" py fix_byte
check "play test scenarios are well formed" py scenarios
check "no unit test check is commented out" py tests_whole
check "the SDK is at its pinned commit" py submodules

CXX=${CXX:-$(command -v clang++ || command -v g++ || command -v c++)}
unit_test() {
    "$CXX" -std=c++20 -Isdk/runtime -Isrc tools/tests/xbe_fixes_test.cpp -o "$TMP/xbe_fixes_test" && "$TMP/xbe_fixes_test"
}
if [ ! -f sdk/runtime/app/xbe_fixes.h ]; then
    later "the unit test and whether the C++ compiles (run git submodule update --init first)"
elif [ -z "$CXX" ]; then
    later "the unit test and whether the C++ compiles (no C++ compiler here)"
else
    check "unit test: tools/tests/xbe_fixes_test.cpp" unit_test
    check "the C++ compiles (syntax and types only)" py compiles "$CXX"
fi

# The engine's own tests: each prints a line per case and ends with 0 when all passed.
engine_test() {  # NAME [the engine's sources and flags it needs]
    name=$1; shift
    (cd sdk && "$CXX" -std=c++20 -Iruntime -Iruntime/core "tests/$name.cpp" "$@" -o "$TMP/$name" -lpthread) && "$TMP/$name"
}
if [ ! -d sdk/tests ] || [ -z "$CXX" ]; then
    later "the engine's tests in sdk/tests (they need the submodule and a C++ compiler)"
else
    check "engine test: a disc read that fails" engine_test disc_read_test runtime/kernel/disc.cpp
    check "engine test: a sound device that is stuck" engine_test audio_stuck_test
    check "engine test: events reach the longest waiter" engine_test wait_order_test runtime/kernel/objects.cpp
    check "engine test: the size of a window" engine_test window_fit_test
    check "engine test: menus and the HUD on a wide screen" engine_test hud_place_test
    if [ "$(uname)" = Linux ]; then
        check "engine test: where old saves under RecompLauncher stay in use" engine_test old_saves_test
    fi
    if pkg-config --exists sdl3 2>/dev/null; then
        # (words on purpose: pkg-config's flags)
        # shellcheck disable=SC2046
        check "engine test: window events beside a controller" engine_test event_queue_test runtime/core/input.cpp $(pkg-config --cflags --libs sdl3)
    else
        later "the engine test event_queue_test (it needs SDL3)"
    fi
fi

later "build.bat, release.bat and the installer on Windows, and the release workflow's Windows, Linux and macOS builds"
later "the game itself, installed and played from a real copy on Windows, Linux and Mac (tools/tests/run_tests.py needs Windows and the game)"
later "frame times (tools/tests/run_suite.py)"
later "how it looks and sounds"

# ---- the result
echo
commit=$(git rev-parse --short HEAD 2>/dev/null)
if [ -n "$(git status --porcelain 2>/dev/null)" ]; then
    echo "Checked: the working folder on top of $commit, which has changes that are not in a commit."
else
    echo "Checked: commit $commit, in ${SECONDS}s."
fi
if [ -n "$failed" ]; then
    echo "FAILED:$failed"
else
    echo "All checks passed."
fi
echo "NOT CHECKED HERE: $unchecked"
[ -z "$failed" ]
