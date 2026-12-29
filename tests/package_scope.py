# Added for Lysview Dual D05 by Armağan Öztürk on 2026-12-29. See D05-NOTICES.md.
"""Verify the D05 runtime package keeps only the live QML dependency closure."""
import ast
from pathlib import Path
import re

root = Path(__file__).resolve().parents[1]
build = (root / "build.py").read_text()
tree = ast.parse(build)
runtime_qml = None
for node in tree.body:
    if isinstance(node, ast.Assign) and any(isinstance(t, ast.Name) and t.id == "RUNTIME_QML" for t in node.targets):
        runtime_qml = ast.literal_eval(node.value)
        break

expected = {
    "Car.qml", "Choice.qml", "Key.qml", "main.qml", "Panel.qml",
    "Round.qml", "Stop.qml", "Theme.qml", "Toggle.qml",
}
assert set(runtime_qml or ()) == expected
qml_dir = root / "qml"
local_types = {path.stem for path in qml_dir.glob("*.qml")}
for filename in runtime_qml:
    assert (qml_dir / filename).is_file()
    text = (qml_dir / filename).read_text()
    used = set(re.findall(r"(?m)^\s*([A-Z]\w*)\s*\{", text))
    assert used & local_types <= {Path(name).stem for name in runtime_qml}

program = build[build.index("def program():"):build.index("# Auto.exe, from auto/")]
assert '"Web.exe"' not in program and "auto_program()" not in program
assert "import certifi" not in build and "certifi.where()" not in build
print("PASS: D05 packaging excludes disconnected optional QML/processes and retains the live dependency closure")
assets = next(ast.literal_eval(n.value) for n in tree.body if isinstance(n, ast.Assign)
              and any(getattr(t, 'id', '') == 'RUNTIME_IMAGES' for t in n.targets))
assert set(assets) == {p.name for p in qml_dir.glob('*.png')}
assert len(assets) == 5
print('PASS: all five QML image sources listed')
