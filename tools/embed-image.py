#!/usr/bin/env python3
"""Embed a local photo into an agent's HTML template without executing the page."""
import argparse
import base64
from pathlib import Path

LIMIT = 16 * 1024 * 1024
TOKEN = b"__WALLPAPER_IMAGE__"


def read_file(path):
    if not path.is_file():
        raise ValueError(f"Expected a regular file: {path}")
    with path.open("rb") as source:
        data = source.read(LIMIT + 1)
    if len(data) > LIMIT:
        raise ValueError(f"File exceeds 16 MiB: {path}")
    return data


def pack(template, image):
    template.decode("utf-8")
    if b"\0" in template or b"<" not in template or b">" not in template:
        raise ValueError("Expected an HTML template encoded as UTF-8.")
    if template.count(TOKEN) != 1:
        raise ValueError("Put __WALLPAPER_IMAGE__ exactly once in the template.")
    if image.startswith(b"\x89PNG\r\n\x1a\n"):
        kind = b"png"
    elif image.startswith(b"\xff\xd8\xff"):
        kind = b"jpeg"
    elif image.startswith(b"RIFF") and image[8:12] == b"WEBP":
        kind = b"webp"
    else:
        raise ValueError("Use a PNG, JPEG or WebP image.")
    url = b"data:image/" + kind + b";base64," + base64.b64encode(image)
    if len(template) - len(TOKEN) + len(url) > LIMIT:
        raise ValueError("Result exceeds 16 MiB. Resize or compress the photo first.")
    return template.replace(TOKEN, url)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("template", type=Path)
    parser.add_argument("image", type=Path)
    parser.add_argument("-o", "--output", type=Path, default=Path("wallpaper.html"))
    args = parser.parse_args()
    if args.output.suffix.lower() not in {".html", ".htm"}:
        parser.error("Output must end in .html or .htm.")
    try:
        result = pack(read_file(args.template), read_file(args.image))
        with args.output.open("xb") as output:
            output.write(result)
    except (ValueError, OSError) as error:
        parser.error(str(error))
    print(f"Created {args.output} ({len(result):,} bytes). Test it offline before sharing.")


if __name__ == "__main__":
    main()
