"""Package the two Windows games. Only ship files listed here or in the guides."""

from __future__ import annotations
import argparse
from hashlib import sha256
from html.parser import HTMLParser
from pathlib import Path, PurePosixPath
import re
from urllib.parse import unquote, urlsplit
import zipfile

ROOT = Path(__file__).resolve().parents[1]
VERSION = "1.3.0"
TITLE = "都市漫记"
RUN = ["都市漫记.exe", "北京海淀/HaidianField.exe", "重庆/Chongqing.exe"]


class LocalLinks(HTMLParser):
    def __init__(self):
        super().__init__()
        self.targets = set()

    def handle_starttag(self, tag, attrs):
        for attr, address in attrs:
            if attr not in ("src", "href") or not address:
                continue
            url = urlsplit(address)
            if url.scheme or url.netloc or not url.path:
                continue
            self.targets.add(unquote(url.path))


def sha(stream) -> str:
    digest = sha256()
    for block in iter(lambda: stream.read(4 * 1024 * 1024), b""):
        digest.update(block)
    return digest.hexdigest()


def select(root: Path) -> list[str]:
    names = set(RUN + ["开始漫游.txt", "北京海淀/资料/map-data.md", "北京海淀/资料/garden-art.md",
                       "北京海淀/资料/长廊彩画.png", "北京海淀/资料/行记.png",
                       "重庆/资料/行记.png", "重庆/资料/行人来源.txt", "重庆/资料/沿用场景与地图.txt",
                       "重庆/资料/湖畔小院与山林.txt", "重庆/资料/shared.csv"])
    for game, docs, sub in [("北京海淀", ROOT / "docs/credits", "资料/credits"),
                            ("重庆", ROOT / "cities/chongqing/docs", "资料")]:
        for item in docs.iterdir():
            if item.is_file() and item.suffix in {".md", ".txt"}:
                names.add(f"{game}/{sub}/{item.name}")
        names.add(f"{game}/按键与玩法.txt")
        names.add(f"{game}/漫游手册.html")
        guide = (root / game / "漫游手册.html").read_text("utf-8-sig")
        links = LocalLinks()
        links.feed(guide)
        links.targets.update(re.findall(r"""url\(['"]?(资料/画册/[^'")]+)['"]?\)""", guide))
        images = set()
        for target in links.targets:
            if target.startswith("资料/画册/") and re.fullmatch(r"资料/画册/[^/\\]+\.(png|jpg)", target):
                images.add(target)
                names.add(f"{game}/{target}")
            elif f"{game}/{target}" not in names:
                raise ValueError(f"Unexpected local link in {game}: {target}")
        if len(images) != (25 if game == "北京海淀" else 47):
            raise ValueError(f"Missing gallery pictures in {game}: {len(images)}")
    for file in names:
        path = root / file
        if path.resolve() != path or not path.is_file() or not path.stat().st_size:
            raise ValueError(f"Missing, redirected or empty file: {path}")
        if file.endswith((".html", "按键与玩法.txt", "开始漫游.txt")):
            text = path.read_text("utf-8-sig")
            if VERSION not in text or re.search(r"(?i)\b[a-z]:[\\/]|file://", text):
                raise ValueError(f"Check version and absolute paths: {file}")
    return sorted(names)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("folder", type=Path, help="Prepared Windows folder including both offline guides")
    ap.add_argument("output", type=Path, help="Directory for new ZIP")
    ap.add_argument("--list", action="store_true", help="Only check and list files")
    args = ap.parse_args()
    root = args.folder.resolve(strict=True)
    members = select(root)
    if args.list:
        print(*members, sep="\n")
        return
    args.output.mkdir(parents=True, exist_ok=True)
    name = args.output / f"CityJournal-v{VERSION}-Windows-x64.zip"
    if name.exists():
        raise FileExistsError(name)
    pending = name.with_suffix(".zip.partial")
    expected = {}
    with zipfile.ZipFile(pending, "x", zipfile.ZIP_DEFLATED, compresslevel=4) as package:
        for leaf in members:
            path = root / leaf
            arc = str(PurePosixPath(TITLE, leaf))
            with path.open("rb") as stream:
                expected[arc] = sha(stream)
            package.write(path, arc)
    # Reading each entry to the end checks ZIP CRC and verifies the exact bytes
    # against the digest from the prepared game, including both embedded PCKs.
    with zipfile.ZipFile(pending) as package:
        if package.namelist() != list(expected):
            raise ValueError("Unexpected member names")
        for arc, digest in expected.items():
            with package.open(arc) as stream:
                if sha(stream) != digest:
                    raise ValueError(f"SHA-256 failed: {arc}")
    pending.rename(name)
    with name.open("rb") as stream:
        value = sha(stream)
    print(f"{len(members)} verified files, {name.stat().st_size:,} bytes")
    print(f"{value}  {name.name}")


if __name__ == "__main__":
    main()
