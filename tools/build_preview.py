"""Export a clean, isolated-save preview from a committed Little Orbit revision."""
import argparse
import hashlib
import io
import os
from pathlib import Path
import re
import subprocess
import tarfile
import tempfile

VERSION = "4.4.1"
ROOT = Path(__file__).resolve().parents[1]
TARGETS = {
    "windows": ("Windows Desktop", "Little Orbit Preview.exe", "windows_release_x86_64.exe"),
    "linux": ("Linux", "Little Orbit Preview.x86_64", "linux_release.x86_64"),
}


def run(cmd, cwd=ROOT, env=None):
    result = subprocess.run(cmd, cwd=cwd, env=env, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    print(result.stdout, end="", flush=True)
    if result.returncode or re.search(r"(?m)^(?:ERROR:|SCRIPT ERROR:)", result.stdout):
        raise SystemExit(result.returncode or 1)
    return result.stdout


def export_project(godot, templates, out, revision, targets):
    version = run([godot, "--version"])
    if not re.search(r"(?m)^" + re.escape(VERSION) + r"\.stable\.", version):
        raise SystemExit(f"Use Godot {VERSION} stable, which matches the export templates.")
    archive = subprocess.check_output([
        "git", "archive", revision, "project.godot", "assets", "data", "scenes", "scripts", "ui"
    ], cwd=ROOT)
    tmp_parent = ROOT / "work" / "tmp"
    tmp_parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="little-orbit-preview-", dir=tmp_parent) as folder:
        scratch = Path(folder)
        src = scratch / "source"
        src.mkdir()
        with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
            tar.extractall(src, filter="data")
        env = os.environ.copy()
        for variable, name in [("XDG_DATA_HOME", "data"), ("XDG_CONFIG_HOME", "config"), ("XDG_CACHE_HOME", "cache"),
                               ("APPDATA", "appdata"), ("LOCALAPPDATA", "localappdata")]:
            (scratch / name).mkdir()
            env[variable] = str(scratch / name)
        config = src / "project.godot"
        project = config.read_text(encoding="utf-8")
        project, replacements = re.subn(r'^config/name\s*=\s*.+$',
                         'config/name = "Little Orbit Preview"\n'
                         'config/use_custom_user_dir = true\n'
                         'config/custom_user_dir_name = "Little Orbit Preview"',
                         project, count=1, flags=re.M)
        if replacements != 1:
            raise SystemExit('Cannot set a separate preview save directory: project name is missing.')
        project = re.sub(r"(?m)^window/size/mode=\d+$", "window/size/mode=0", project)
        project = project.replace("window/size/window_width_override=1600", "window/size/window_width_override=1280")
        project = project.replace("window/size/window_height_override=900", "window/size/window_height_override=720")
        config.write_text(project, encoding="utf-8")
        presets = []
        for index, key in enumerate(targets):
            platform, _, template_name = TARGETS[key]
            template_file = (templates / template_name).resolve()
            if not template_file.is_file():
                raise SystemExit(f"Missing {VERSION} template: {template_file}")
            path = template_file.as_posix().replace('"', '\\"')
            presets.append(f'''[preset.{index}]
name="{key}"
platform="{platform}"
runnable=true
advanced_options=false
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter="data/*.json"
exclude_filter=""
export_path=""
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.{index}.options]
custom_template/release="{path}"
binary_format/embed_pck=true
binary_format/architecture="x86_64"
application/modify_resources=false
application/export_angle=0
application/export_d3d12=0
codesign/enable=false
debug/export_console_wrapper=0
''')
        (src / "export_presets.cfg").write_text("\n".join(presets), encoding="utf-8")
        run([godot, "--headless", "--path", str(src), "--editor", "--quit"], src, env)
        for key in targets:
            _, filename, _ = TARGETS[key]
            destination = out / filename
            run([godot, "--headless", "--path", str(src), "--export-release", key, str(destination)], src, env)
            if not destination.is_file():
                raise SystemExit(f"No build was generated: {destination}")
            with destination.open("rb") as binary:
                print(f"{hashlib.file_digest(binary, 'sha256').hexdigest()}  {filename}", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, type=Path)
    parser.add_argument("--templates", required=True, type=Path, help="Official Godot 4.4.1 export templates folder")
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--revision", default="HEAD")
    parser.add_argument("--platform", choices=list(TARGETS), action="append", dest="targets")
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    export_project(str(args.godot.resolve()), args.templates.resolve(), args.out.resolve(), args.revision,
                   args.targets or ["windows"])


if __name__ == "__main__":
    main()
