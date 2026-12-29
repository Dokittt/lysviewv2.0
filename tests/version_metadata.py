# Added for Lysview Dual D05 by Armağan Öztürk on 2026-12-29. See D05-NOTICES.md.
"""Verify the D05 display version and generated package manifest without building binaries."""
from pathlib import Path
import re
import sys
import tempfile

sys.path.insert(0, "ihu")
import manifest

config = manifest.read_conf("app.conf")
assert config["VersionName"] == "Lysview Dual 2.0.2-D05"
assert config["VersionTag"] == "2.0.2-D05"
assert config["PackageID"] == "0x000000B9"
assert config["Version"] == "15"

with tempfile.TemporaryDirectory() as folder:
    output = Path(folder) / "ManifestFile.ini"
    manifest.write_manifest(config, str(output))
    text = output.read_bytes().decode("utf-16")
    assert re.search(r'^ApplicationVersion\s*=\s*15$', text, re.M)
    assert re.search(r'^BuildVersion = "vLysview Dual 2\.0\.2-D05"$', text, re.M)

print("PASS: D05 display version and generated manifest identity")
