"""Export Little Orbit to a static site using the official Godot 4.4.1 Web template."""
import argparse
import gzip
import hashlib
import io
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tarfile
import tempfile

from build_preview import ROOT, VERSION, run

ASSETS = ("project.godot", "assets", "data", "scenes", "scripts", "ui", "web")
CHUNK_BYTES = 15 * 1024 * 1024
LOADER_ORIGINAL = 'loadPromise = preloader.loadPromise(`${loadPath}.wasm`, size, true);'
LOADER_STATIC = 'loadPromise = window.LittleOrbitWeb.wasmResponse(`${loadPath}.wasm.gz`);'


def build(godot: Path, template: Path, out: Path, revision: str):
    binary = str(godot.resolve())
    if not re.search(r"(?m)^" + re.escape(VERSION) + r"\.stable\.", run([binary, "--version"])):
        raise SystemExit(f"Use official Godot {VERSION} stable.")
    if template.name != "web_nothreads_release.zip":
        raise SystemExit("Use the matching official web_nothreads_release.zip template.")
    template = template.resolve()
    out = out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    if any(out.iterdir()):
        raise SystemExit(f"Choose an empty output directory: {out}")
    tmp_parent = ROOT / "work" / "tmp"
    tmp_parent.mkdir(parents=True, exist_ok=True)
    tar_data = subprocess.check_output(["git", "archive", revision, *ASSETS], cwd=ROOT)
    with tempfile.TemporaryDirectory(prefix="little-orbit-web-", dir=tmp_parent) as folder:
        staging = Path(folder)
        project = staging / "project"
        original = staging / "original"
        project.mkdir()
        original.mkdir()
        with tarfile.open(fileobj=io.BytesIO(tar_data)) as tar:
            tar.extractall(project, filter="data")
        env = os.environ.copy()
        for key, child in (("XDG_CONFIG_HOME", "config"), ("XDG_DATA_HOME", "data"), ("XDG_CACHE_HOME", "cache"),
                           ("APPDATA", "appdata"), ("LOCALAPPDATA", "localappdata"), ("TMPDIR", "tmp")):
            directory = staging / child
            directory.mkdir()
            env[key] = str(directory)
        template_dir = staging / "data" / "godot" / "export_templates" / (VERSION + ".stable")
        template_dir.mkdir(parents=True)
        debug_template = template.with_name("web_nothreads_debug.zip")
        if not debug_template.is_file():
            raise SystemExit("Put the official web_nothreads_debug.zip beside the release template.")
        shutil.copyfile(template, template_dir / template.name)
        shutil.copyfile(debug_template, template_dir / debug_template.name)
        escaped = template.as_posix().replace('"', '\\"')
        (project / "export_presets.cfg").write_text(f"""[preset.0]
name="Chrome"
platform="Web"
runnable=true
advanced_options=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter="data/*.json"
exclude_filter=""
export_path=""
patches=PackedStringArray()
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.0.options]
custom_template/release="{escaped}"
variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=false
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
progressive_web_app/enabled=false
""", encoding="utf-8")
        run([binary, "--headless", "--path", str(project), "--editor", "--quit"], project, env)
        run([binary, "--headless", "--path", str(project), "--export-release", "Chrome",
             str(original / "orbit.html")], project, env)
        pack = original / "orbit.pck"
        with pack.open("rb") as source:
            fingerprint = hashlib.file_digest(source, "sha256").hexdigest()[:16]
        base = "orbit-" + fingerprint
        source_js = (original / "orbit.js").read_text(encoding="utf-8")
        if source_js.count(LOADER_ORIGINAL) != 1:
            raise SystemExit("Godot's loader changed; confirm its streaming WASM API before adapting it.")
        (out / f"runtime-{fingerprint}.js").write_text(source_js.replace(LOADER_ORIGINAL, LOADER_STATIC), encoding="utf-8")
        with (original / "orbit.wasm").open("rb") as uncompressed:
            with (out / f"{base}.wasm.gz").open("wb") as raw:
                with gzip.GzipFile(filename="", fileobj=raw, mode="wb", mtime=0) as compressed:
                    shutil.copyfileobj(uncompressed, compressed)
        for kind in ("audio.worklet.js", "audio.position.worklet.js"):
            shutil.copyfile(original / f"orbit.{kind}", out / f"{base}.{kind}")
        parts = []
        with pack.open("rb") as source:
            while data := source.read(CHUNK_BYTES):
                name = f"{base}.pck.{len(parts):02d}.bin"
                (out / name).write_bytes(data)
                parts.append({"path":name, "bytes":len(data)})
        (out / "release.json").write_text(json.dumps({"base":base, "parts":parts}, separators=(",", ":")), encoding="utf-8")
        html = (project / "web" / "index.html").read_text(encoding="utf-8").replace("__BUILD__", fingerprint)
        (out / "index.html").write_text(html, encoding="utf-8")
        for path in ("shell.css", "shell.js"):
            shutil.copyfile(project / "web" / path, out / path)
        for path in sorted(out.iterdir()):
            size = path.stat().st_size
            if size > CHUNK_BYTES:
                raise SystemExit(f"Asset too large for the static host: {path} ({size} bytes)")
            print(f"{size:>10} {path.name}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, type=Path)
    parser.add_argument("--template", required=True, type=Path)
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--revision", default="HEAD")
    args = parser.parse_args()
    build(args.godot, args.template, args.out, args.revision)


if __name__ == "__main__":
    main()
