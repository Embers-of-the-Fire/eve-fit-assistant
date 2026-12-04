"""Generate typed bindings from the centralized error registry."""

from __future__ import annotations

import os
import shutil
import subprocess
import tempfile

from pathlib import Path

from bootstrap.constant import PROJECT_ROOT
from bootstrap.error_registry.emit import emit_dart
from bootstrap.error_registry.emit import emit_rust
from bootstrap.error_registry.emit import emit_typescript
from bootstrap.error_registry.model import load_registry


OUTPUTS = {
    PROJECT_ROOT / "packages/efa_error/dart/lib/src/errors.generated.dart": emit_dart,
    PROJECT_ROOT / "packages/efa_error/ts/src/errors.generated.ts": emit_typescript,
    PROJECT_ROOT / "packages/efa_error/rust/src/errors.generated.rs": emit_rust,
}


def generate_bindings(*, check: bool = False) -> list[Path]:
    """Generate all bindings, or report stale outputs without writing them."""

    registry = load_registry()
    stale: list[Path] = []
    for path, emitter in OUTPUTS.items():
        content = emitter(registry)
        if check:
            formatted = _formatted_copy(path, content)
            if not path.exists() or path.read_text(encoding="utf-8") != formatted:
                stale.append(path)
            continue
        _write_if_changed(path, content)
    if check and stale:
        formatted = "\n".join(f"  - {path.relative_to(PROJECT_ROOT)}" for path in stale)
        raise ValueError(f"Generated error bindings are stale:\n{formatted}")
    return list(OUTPUTS)


def _formatted_copy(path: Path, content: str) -> str:
    """Format a temporary sibling exactly as the codegen step formats outputs."""

    descriptor, temporary_name = tempfile.mkstemp(
        dir=path.parent,
        prefix=".error-check-",
        suffix=path.suffix,
    )
    os.close(descriptor)
    temporary = Path(temporary_name)
    try:
        temporary.write_text(content, encoding="utf-8")
        if path.suffix == ".dart":
            command = [shutil.which("dart") or "dart", "format", str(temporary)]
        elif path.suffix == ".ts":
            command = [
                shutil.which("pnpm") or "pnpm",
                "biome",
                "check",
                "--write",
                "--vcs-enabled=false",
                str(temporary),
            ]
        elif path.suffix == ".rs":
            command = [
                shutil.which("rustfmt") or "rustfmt",
                "--edition",
                "2024",
                str(temporary),
            ]
        else:
            raise ValueError(f"Unsupported generated output type: {path}")
        result = subprocess.run(
            command,
            cwd=PROJECT_ROOT,
            capture_output=True,
            text=True,
            check=False,
        )
        if result.returncode != 0:
            raise ValueError(
                f"Failed to format temporary generated output for {path}:\n"
                f"{result.stdout}{result.stderr}"
            )
        return temporary.read_text(encoding="utf-8")
    finally:
        temporary.unlink(missing_ok=True)


def _write_if_changed(path: Path, content: str) -> None:
    if path.exists() and path.read_text(encoding="utf-8") == content:
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    descriptor, temporary_name = tempfile.mkstemp(dir=path.parent, prefix=f".{path.name}.")
    try:
        with os.fdopen(descriptor, "w", encoding="utf-8") as temporary:
            temporary.write(content)
        Path(temporary_name).replace(path)
    except BaseException:
        Path(temporary_name).unlink(missing_ok=True)
        raise
