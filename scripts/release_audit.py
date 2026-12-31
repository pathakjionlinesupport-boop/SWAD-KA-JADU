"""Read-only release size and duplicate asset report. Never deletes files."""
from collections import defaultdict
from hashlib import sha256
from pathlib import Path
from zipfile import ZipFile

for path in (Path("build/app/outputs/flutter-apk/app-release.apk"),
             Path("build/app/outputs/bundle/release/app-release.aab")):
    if not path.is_file():
        raise SystemExit(f"Missing release package: {path}")
    print(f"\n{path.name}: {path.stat().st_size / 1048576:.2f} MiB")
    with ZipFile(path) as archive:
        groups = defaultdict(int)
        assets = defaultdict(list)
        for entry in archive.infolist():
            if entry.is_dir():
                continue
            name = entry.filename
            category = ("native libraries" if name.endswith(".so") else
                        "Flutter assets" if "flutter_assets/" in name else "other")
            groups[category] += entry.compress_size
            if "flutter_assets/assets/" in name:
                assets[sha256(archive.read(entry)).hexdigest()].append(name)
        for category, size in sorted(groups.items()):
            print(f"  {category}: {size / 1048576:.2f} MiB compressed")
        duplicates = [names for names in assets.values() if len(names) > 1]
        print(f"  Identical asset groups: {len(duplicates)}")
        for names in duplicates:
            print("  Review only: " + ", ".join(names))
        print("  No files deleted. Identical content does not prove an asset is unused.")
