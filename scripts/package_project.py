"""Package both coursework modes and current results; exclude temp/history/toolbox installation."""
from pathlib import Path
import zipfile

root = Path(__file__).resolve().parents[1]
target = root / "output" / "ABB_IRB1600_自编与工具箱.zip"
files = list(root.glob("*.m")) + [root / x for x in ("README.md", "GLOSSARY.md", ".gitignore", ".gitattributes")]
for name in ("+pallet", "assets", "tests", "third_party", "scripts"):
    files.extend(
        p for p in (root / name).rglob("*")
        if p.is_file() and not {"__pycache__", "bin", "obj"}.intersection(p.relative_to(root).parts)
    )
files.extend(root / "docs" / name for name in ("算法说明.md", "作业要求对照.md", "ABB改进验证.md", "工具箱建模与验证.md", "Nuke工业全景.md"))
for name in ("simulation", "toolbox", "nuke"):
    files.extend(p for p in (root / "output" / name).iterdir() if p.is_file() and (
        p.suffix in {".csv", ".mat", ".json", ".png", ".mp4"} or
        p.name in {"final_validation.log", "self_regression.log", "final_media.log", "video_readback.log", "layout_validation.log", "comparison.log", "continuous.log"}))
with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as archive:
    for path in sorted(set(files)):
        archive.write(path, path.relative_to(root).as_posix())
with zipfile.ZipFile(target) as archive:
    assert archive.testzip() is None
    assert "+pallet/toolboxModel.m" in archive.namelist()
    assert "+pallet/panorama.m" in archive.namelist()
    assert "assets/environment/panorama.html" in archive.namelist()
    for layer in ("sky", "ridge", "town", "court"):
        assert f"assets/environment/{layer}.png" in archive.namelist()
    for name in ("console.mp4", "idle.mp4", "motion.png", "toolbox.png", "verification.png"):
        assert f"output/nuke/{name}" in archive.namelist()
    assert "output/toolbox/palletizer_demo.mp4" in archive.namelist()
    print(f"Package verified: {len(archive.namelist())} files, {target.stat().st_size} bytes")
print(target)
