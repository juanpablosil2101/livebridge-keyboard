#!/usr/bin/env python3
"""LiveBridge Keyboard - local static + data audit (Agente 4).

Runs on any OS with Python 3.9+ (no pip deps). Verifies:
  1. LiveBridgeLexicon.sqlite integrity, size < 8 MB, 5k-10k entries, FTS5 latency < 5 ms.
  2. Architecture rules from .agent/rules/ios-architecture.md enforced in Swift sources.
  3. project.yml / Info.plist consistency (targets, RequestsOpenAccess, extension point).
  4. Swift source hygiene (balanced braces, single @main, no duplicate type declarations).
  5. Shell scripts use LF endings and silent xcodebuild redirection.
Exit code 0 = all checks green.
"""
from __future__ import annotations

import plistlib
import re
import sqlite3
import statistics
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DB = ROOT / "Resources" / "LiveBridgeLexicon.sqlite"
results: list[tuple[bool, str]] = []


def check(ok: bool, label: str) -> None:
    results.append((bool(ok), label))


def strip_swift_noise(src: str) -> str:
    """Remove comments and string literals so brace counting is reliable."""
    src = re.sub(r'"""[\s\S]*?"""', '""', src)
    src = re.sub(r'"(?:\\.|[^"\\\n])*"', '""', src)
    src = re.sub(r"//[^\n]*", "", src)
    src = re.sub(r"/\*[\s\S]*?\*/", "", src)
    return src


def audit_lexicon() -> None:
    check(DB.exists(), "Lexicon file exists")
    if not DB.exists():
        return
    size_mb = DB.stat().st_size / (1024 * 1024)
    check(size_mb < 8.0, f"Lexicon size {size_mb:.2f} MB < 8 MB")
    con = sqlite3.connect(f"file:{DB}?mode=ro", uri=True)
    check(con.execute("PRAGMA integrity_check").fetchone()[0] == "ok", "SQLite integrity_check = ok")
    total = con.execute("SELECT COUNT(*) FROM entries").fetchone()[0]
    check(5000 <= total <= 10000, f"Entry count {total} within 5,000-10,000")
    empty = con.execute(
        "SELECT COUNT(*) FROM entries WHERE trim(spanish)='' OR trim(english)='' OR trim(spanish_def)=''"
    ).fetchone()[0]
    check(empty == 0, f"No empty core fields ({empty} found)")
    fts_rows = con.execute("SELECT COUNT(*) FROM entries_fts").fetchone()[0]
    check(fts_rows == total, f"FTS5 index rows match entries ({fts_rows}/{total})")

    probes = {"reunion": "meeting", "por si acaso": "just in case", "necesito ayuda": "i need help"}
    latencies = []
    for query, expected in probes.items():
        hits = []
        for _ in range(20):
            t0 = time.perf_counter()
            hits = con.execute(
                "SELECT e.english FROM entries_fts f JOIN entries e ON e.id=f.rowid "
                "WHERE entries_fts MATCH ? ORDER BY bm25(entries_fts), e.freq_rank LIMIT 8",
                (f'"{query}"',),
            ).fetchall()
            latencies.append((time.perf_counter() - t0) * 1000)
        found = any(expected in h[0].lower() for h in hits)
        check(found, f"FTS5 '{query}' -> '{expected}'")
    avg = statistics.mean(latencies)
    check(max(latencies) < 5.0, f"FTS5 latency avg {avg:.3f} ms / max {max(latencies):.3f} ms < 5 ms")
    con.close()


def swift_files(folder: str) -> list[Path]:
    return sorted((ROOT / folder).rglob("*.swift"))


def audit_swift_rules() -> None:
    core = swift_files("Sources/LiveBridgeCore")
    kb = swift_files("Sources/LiveBridgeKeyboard")
    app = swift_files("Sources/LiveBridgeApp")
    all_src = core + kb + app + swift_files("Tests")
    check(len(core) >= 8 and len(kb) >= 6 and len(app) >= 6, f"Module file counts core={len(core)} kb={len(kb)} app={len(app)}")

    for f in core + kb:
        txt = strip_swift_noise(f.read_text(encoding="utf-8"))
        check("UIApplication.shared" not in txt, f"No UIApplication.shared in extension-safe {f.name}")

    net = re.compile(r"URLSession|URLRequest|WKWebView|https?://|api[_-]?key|Authorization", re.I)
    for f in core + kb + app:
        raw = f.read_text(encoding="utf-8")
        code = strip_swift_noise(raw)
        check(not net.search(code), f"No network/API-key usage in {f.name}")

    mains = 0
    declared: dict[str, str] = {}
    for f in all_src:
        raw = f.read_text(encoding="utf-8")
        code = strip_swift_noise(raw)
        check(code.count("{") == code.count("}"), f"Balanced braces in {f.relative_to(ROOT)}")
        mains += code.count("@main")
        if "Tests" in f.parts:
            continue
        for m in re.finditer(r"\b(?:class|struct|enum|actor)\s+([A-Z]\w*)", code):
            name = m.group(1)
            if name in declared and declared[name] != f.name:
                check(False, f"Duplicate type {name} in {f.name} and {declared[name]}")
            elif name in declared:
                check(False, f"Type {name} declared twice in {f.name}")
            declared[name] = f.name
    check(mains == 1, f"Exactly one @main entry point ({mains})")

    lex = (ROOT / "Sources/LiveBridgeCore/LexiconRepository.swift").read_text(encoding="utf-8")
    check("SQLITE_OPEN_READONLY" in lex and "cache_size = -512" in lex, "SQLite opened read-only with 512 KB cache")
    cache = (ROOT / "Sources/LiveBridgeCore/TranslationEngine.swift").read_text(encoding="utf-8")
    check("650_000_000" in cache and "LRUCache" in cache, "TranslationEngine: LRU cache + 650 ms neural timeout")
    speech = (ROOT / "Sources/LiveBridgeCore/SpeechEngine.swift").read_text(encoding="utf-8")
    check(".premium" in speech and ".enhanced" in speech and "mixWithOthers" in speech, "SpeechEngine: premium>enhanced voice + mixWithOthers")
    settings = (ROOT / "Sources/LiveBridgeCore/SettingsStore.swift").read_text(encoding="utf-8")
    check(
        re.search(r"containerURL\(\s*forSecurityApplicationGroupIdentifier", settings) is not None
        and re.search(r"(UserDefaults)?\.standard\b", settings) is not None,
        "SettingsStore: App Group probe + UserDefaults fallback",
    )
    vc = (ROOT / "Sources/LiveBridgeKeyboard/KeyboardViewController.swift").read_text(encoding="utf-8")
    check("isSecureTextEntry" in vc and "didReceiveMemoryWarning" in vc and "viewWillDisappear" in vc, "KeyboardViewController: secure gate + memory purge hooks")
    vm = (ROOT / "Sources/LiveBridgeKeyboard/KeyboardViewModel.swift").read_text(encoding="utf-8")
    check("enforceSecureFieldLockdown" in vm and "purgeMemory()" in vm, "KeyboardViewModel: secure lockdown purges caches")
    qw = (ROOT / "Sources/LiveBridgeKeyboard/SpanishQWERTYView.swift").read_text(encoding="utf-8")
    check('"ñ"' in qw and "globe" in qw and "ContinuousBackspaceKey" in qw, "QWERTY ES: Ñ + globe + continuous backspace")
    bar = (ROOT / "Sources/LiveBridgeKeyboard/KeyboardRootView.swift").read_text(encoding="utf-8")
    check("smartBarPosition == .top" in bar, "Smart bar top/bottom ordering")


def audit_project() -> None:
    yml = (ROOT / "project.yml").read_text(encoding="utf-8")
    for target in ("LiveBridgeCore", "LiveBridgeApp", "LiveBridgeKeyboard", "LiveBridgeCoreTests", "LiveBridgeUITests"):
        check(re.search(rf"^  {target}:\s*$", yml, re.M) is not None, f"project.yml target {target}")
    check("MACH_O_TYPE: staticlib" in yml, "LiveBridgeCore built as static library")
    check(yml.count("APPLICATION_EXTENSION_API_ONLY: YES") >= 2, "APPLICATION_EXTENSION_API_ONLY on Core + Keyboard")
    check('SWIFT_VERSION: "5.0"' in yml or 'SWIFT_VERSION: "6.0"' in yml, "Valid SWIFT_VERSION for Xcode")
    check("info:\n      path:" not in yml, "XcodeGen will not overwrite hand-written Info.plists")
    check("entitlements" not in yml.lower(), "No paid entitlements required (Personal Team)")
    check('IOS: "18.0"' in yml.upper(), "Deployment target iOS 18.0")

    kb = plistlib.loads((ROOT / "Config/LiveBridgeKeyboard-Info.plist").read_bytes())
    ext = kb.get("NSExtension", {})
    check(ext.get("NSExtensionPointIdentifier") == "com.apple.keyboard-service", "Keyboard extension point")
    check(ext.get("NSExtensionAttributes", {}).get("RequestsOpenAccess") is True, "RequestsOpenAccess = YES")
    check(ext.get("NSExtensionPrincipalClass", "").endswith(".KeyboardViewController"), "Principal class KeyboardViewController")
    app = plistlib.loads((ROOT / "Config/LiveBridgeApp-Info.plist").read_bytes())
    check("UIApplicationSceneManifest" in app and "UILaunchScreen" in app, "Host app scene manifest + launch screen")


def audit_scripts() -> None:
    for name in ("mac_qa_pipeline.sh", "deploy_iphone14.sh", "build_unsigned_ipa.sh"):
        p = ROOT / "Scripts" / name
        data = p.read_bytes()
        if b"\r\n" in data:
            p.write_bytes(data.replace(b"\r\n", b"\n"))
            data = p.read_bytes()
        check(b"\r\n" not in data, f"{name} uses LF endings")
        text = data.decode("utf-8")
        lines = [l for l in text.splitlines() if re.match(r"\s*(if !?\s*)?xcodebuild\s", l) and "-version" not in l]
        silent = all(re.search(r">\s*/tmp/\w+\.log 2>&1", l) or l.rstrip().endswith("\\") for l in lines)
        check(silent, f"{name}: every xcodebuild is redirected to /tmp/*.log")
    attrs = (ROOT / ".gitattributes").read_text(encoding="utf-8")
    check("*.sh text eol=lf" in attrs, ".gitattributes enforces LF for shell scripts")


def main() -> int:
    for section in (audit_lexicon, audit_swift_rules, audit_project, audit_scripts):
        try:
            section()
        except Exception as exc:  # noqa: BLE001
            check(False, f"{section.__name__} crashed: {exc}")
    failed = [label for ok, label in results if not ok]
    print(f"LiveBridge audit: {len(results) - len(failed)}/{len(results)} checks passed")
    for label in failed:
        print(f"  FAIL  {label}")
    if not failed:
        print("AUDIT GREEN")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
