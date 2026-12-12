"""在 GitHub 的原生桌面运行器上导出、解压并启动两款试玩版。"""

import hashlib
import os
import plistlib
import shutil
import subprocess
import sys
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
TEMP = Path(os.environ["RUNNER_TEMP"]) / "playtest"
MAC = sys.platform == "darwin"
PLATFORM = "macOS-universal" if MAC else "Windows-x64"
BASE = "https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_"
GAMES = [
    ("02-tower-defense", "CloudBakery", "云朵面包房", "按空格选用推荐阵容，在两个加号格放吐司猫，再按空格开波。"),
    ("03-deepfront", "Deepfront", "深空远征：虫潮", "按 Enter 空降，WASD 移动，按住 E 互动，Q 呼叫支援，F1 查看操作。"),
]


def download(url, path, digest):
    subprocess.run(["curl", "-fsSL", "--retry", "3", "-o", path, url], check=True)
    with path.open("rb") as stream:
        actual = hashlib.file_digest(stream, "sha256").hexdigest()
    if actual != digest:
        raise ValueError(f"校验未通过 {path.name}")


def prepare_engine():
    if MAC:
        editor = "macos.arm64.zip"
        digest = "dfeed8673bc0795672fd895cec7ec0b0a7fe11185b1bff75cfe9883af6f1868a"
        data = Path.home() / "Library/Application Support/Godot"
    else:
        editor = "win64.exe.zip"
        digest = "a7e86c1dcbf8a1846f5f26c3d35a2bdd222459b5fc74c52f13f4422941e38001"
        data = Path(os.environ["APPDATA"]) / "Godot"
    archive = TEMP / "editor.zip"
    download(BASE + editor, archive, digest)
    if MAC:
        subprocess.run(["ditto", "-x", "-k", archive, TEMP], check=True)
        godot = TEMP / "Godot.app/Contents/MacOS/Godot"
    else:
        with ZipFile(archive) as source:
            source.extractall(TEMP)
        godot = next(TEMP.glob("*win64_console.exe"))
    download(BASE + "export_templates.tpz", TEMP / "templates.zip",
             "b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78")
    folder = data / "export_templates/4.8.stable"
    folder.mkdir(parents=True, exist_ok=True)
    with ZipFile(TEMP / "templates.zip") as source:
        for entry in source.namelist():
            name = Path(entry).name
            for_windows = "x86_64" in name and name.endswith((".exe", ".dll"))
            if name == "version.txt" or (name == "macos.zip" if MAC else for_windows):
                with source.open(entry) as src, (folder / name).open("wb") as dest:
                    shutil.copyfileobj(src, dest)
    return godot


def package(godot, directory, name, title, intro):
    project = ROOT / "games" / directory
    target = TEMP / name
    target.mkdir()
    app = name + (".app" if MAC else ".exe")
    preset = "macOS" if MAC else "Windows Desktop"
    base = [godot, "--headless", "--path", project]
    subprocess.run(base + ["--import"], check=True)
    for test in sorted((project / "tests").glob("*.gd")):
        subprocess.run(base + ["--script", f"res://tests/{test.name}"], check=True)
    subprocess.run(base + ["--export-release", preset, target / app], check=True)

    for file in TEMP.glob("Godot-*.txt"):
        shutil.copyfile(file, target / file.name)
    link = f"https://github.com/nightgopher/godot-lab/tree/{os.environ['GITHUB_SHA']}/games/{directory}"
    (target / "开始游戏.txt").write_text(
        f"《{title}》\n\n完整解压后打开 {app}，请保留同目录的文件。需要中文字体和键鼠。\n"
        f"{intro}\n\n详细操作\n{link}\n\n使用 Godot 4.8 制作。引擎与第三方许可见附带的 Godot 文本文件。\n",
        encoding="utf-8-sig")
    archive = ROOT / "dist" / f"{name}-{PLATFORM}.zip"
    unpack = TEMP / f"check-{name}"
    if MAC:
        subprocess.run(["ditto", "-c", "-k", "--keepParent", "--norsrc", target, archive], check=True)
        subprocess.run(["ditto", "-x", "-k", archive, unpack], check=True)
        bundle = unpack / name / app
        with (bundle / "Contents/Info.plist").open("rb") as file:
            executable = bundle / "Contents/MacOS" / plistlib.load(file)["CFBundleExecutable"]
        subprocess.run(["lipo", executable, "-verify_arch", "arm64", "x86_64"], check=True)
        subprocess.run(["codesign", "--verify", "--deep", "--strict", bundle], check=True)
    else:
        shutil.make_archive(str(archive.with_suffix("")), "zip", TEMP, name)
        shutil.unpack_archive(archive, unpack)
        executable = unpack / name / app
        if not executable.with_suffix(".pck").is_file():
            raise FileNotFoundError("缺少游戏数据包")

    log = TEMP / f"{name}.log"
    subprocess.run([executable, "--headless", "--verbose", "--quit-after", "120",
                    "--log-file", log], cwd=unpack, check=True, timeout=60)
    text = log.read_text(encoding="utf-8")
    if "ERROR:" in text or "res://scenes/main" not in text:
        raise RuntimeError(text[-3000:])
    print(f"Verified {archive.name} ({archive.stat().st_size} bytes)")


if __name__ == "__main__":
    if not (MAC or sys.platform == "win32") or os.environ.get("GITHUB_ACTIONS") != "true":
        sys.exit("请在 GitHub Actions 的 Windows 或 macOS 运行器中执行。")
    TEMP.mkdir()
    (ROOT / "dist").mkdir(exist_ok=True)
    engine = prepare_engine()
    notices = "https://raw.githubusercontent.com/godotengine/godot/4.8-stable/"
    download(notices + "LICENSE.txt", TEMP / "Godot-LICENSE.txt",
             "b0435e3b3e4e55238f05f4b306f30524a1b2e20147810d436eaa554fa6855c80")
    download(notices + "COPYRIGHT.txt", TEMP / "Godot-COPYRIGHT.txt",
             "6acd88cfabbcdca0e435cb90b2f90145e06bdd84231b63a420a9ee3585f1a07a")
    for game in GAMES:
        package(engine, *game)
