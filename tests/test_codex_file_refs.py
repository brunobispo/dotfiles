"""Run with python3 -m unittest discover -s tests."""

import concurrent.futures
import json
import os
from pathlib import Path
import runpy
import shutil
import subprocess
import sys
import tempfile
import unittest


REPO = Path(__file__).resolve().parents[1]
HOOK = runpy.run_path(str(REPO / "bin/codex-cache-file-refs"))
FZF = shutil.which("fzf") or str(Path.home() / ".local/share/nvim/lazy/fzf/bin/fzf")


class CodexFileRefsTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.base = Path(self.temporary.name).resolve()
        self.project = self.base / "project"
        self.project.mkdir()
        (self.project / "example.py").write_text("hello\n")
        self.cache = self.base / "cache"

    def event(self, session="session", turn="turn", message="`example.py:2:3`"):
        return dict(cwd=str(self.project), session_id=session, turn_id=turn,
                    last_assistant_message=message)

    def records(self):
        return [json.loads(path.read_text()) for path in self.cache.glob("v2/*/*.json")]

    def test_extraction(self):
        message = (
            "[file](example.py:2:3) `example.py:2:3` "
            "[hash](example.py#L4C5) `a/example.py` "
            "[web](https://example.com/file) `missing.py`"
        )
        refs = HOOK["extract_references"](message, self.project, self.project)
        self.assertEqual([(r["line"], r["column"]) for r in refs],
                         [(2, 3), (4, 5), (None, None)])
        self.assertTrue(all(r["path"] == str(self.project / "example.py") for r in refs))

    def test_plain_file_reference(self):
        refs = HOOK["extract_references"](
            "The logic is in example.py:2. See example.py:2 again.",
            self.project, self.project,
        )
        self.assertEqual([(r["line"], r["column"]) for r in refs], [(2, None)])

    def test_empty_replies_and_repeated_events(self):
        HOOK["cache_response"](self.event(), self.cache)
        HOOK["cache_response"](self.event(turn="followup", message="Done."), self.cache)
        HOOK["cache_response"](self.event(message="`example.py:7`"), self.cache)
        records = self.records()
        self.assertEqual(len(records), 2)
        useful = next(r for r in records if r["turn_id"] == "turn")
        self.assertEqual(useful["references"][0]["line"], 7)
        self.assertEqual(next(r for r in records if r["turn_id"] == "followup")["references"], [])
        self.assertTrue(all(path.stat().st_mode & 0o777 == 0o600
                            for path in self.cache.glob("v2/*/*.json")))

    def test_concurrent_sessions_and_retention(self):
        def write(index):
            HOOK["cache_response"](self.event(session=f"session-{index}"), self.cache)

        with concurrent.futures.ThreadPoolExecutor(max_workers=8) as executor:
            list(executor.map(write, range(12)))
        self.assertEqual(len(self.records()), 12)
        with concurrent.futures.ThreadPoolExecutor(max_workers=8) as executor:
            list(executor.map(write, range(12, 110)))
        self.assertEqual(len(self.records()), HOOK["HISTORY_LIMIT"])
        self.assertEqual(len({r["session_id"] for r in self.records()}), 100)

    def test_missing_identity_does_not_overwrite(self):
        event = self.event(session=None, turn=None)
        HOOK["cache_response"](event, self.cache)
        HOOK["cache_response"](event, self.cache)
        self.assertEqual(len(self.records()), 2)

    def test_hook_entrypoint(self):
        result = subprocess.run(
            [sys.executable, str(REPO / "bin/codex-cache-file-refs")],
            input=json.dumps(self.event()), env=dict(os.environ, HOME=str(self.base)),
            capture_output=True, text=True, check=True,
        )
        self.assertEqual(json.loads(result.stdout), {})
        records = list((self.base / ".cache/codex/file-refs").glob("v2/*/*.json"))
        self.assertEqual(len(records), 1)
        self.assertEqual(json.loads(records[0].read_text())["references"][0]["line"], 2)

    @unittest.skipUnless(Path(FZF).is_file(), "fzf is required")
    def test_fzf_hidden_identity(self):
        entries = "1\tfile.lua:1\tnested\n2\tfile.lua:99:99\tnested\n"
        for query, expected in [("file.lua:99", "2\tfile.lua:99:99\tnested"),
                                ("nested", entries.strip())]:
            result = subprocess.run(
                [FZF, "--delimiter=\t", "--with-nth=2..", "--nth=..", f"--filter={query}"],
                input=entries, env=dict(os.environ, FZF_DEFAULT_OPTS=""),
                capture_output=True, text=True, check=True,
            )
            self.assertEqual(result.stdout.strip(), expected)

    @unittest.skipUnless(shutil.which("nvim"), "Neovim is required")
    def test_neovim_picker(self):
        env = dict(os.environ, HOME=str(self.base), CODEX_TEST_DIR=str(self.base),
                   DOTFILES_TEST_ROOT=str(REPO))
        result = subprocess.run(
            ["nvim", "--headless", "-u", "NONE", "-i", "NONE", "-l",
             str(REPO / "tests/codex_file_refs_spec.lua")],
            env=env, capture_output=True, text=True, timeout=30,
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)


if __name__ == "__main__":
    unittest.main()
