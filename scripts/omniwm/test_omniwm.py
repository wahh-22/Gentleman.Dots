#!/usr/bin/env python3
"""Exercise the OmniWM activation and quota summary without live services."""

import json
import os
import re
import shlex
import shutil
import stat
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ACTIVATION = ROOT / "scripts/omniwm/activate.sh"
CONFIG = ROOT / "omniwm"
SHELL = CONFIG / "shell"
PROFILE_WIDGETS = SHELL / "gentleman/widgets"
RETIRED_WIDGETS = {
    "battery-details", "battery-details-center", "clock", "clock-center",
    "control-center", "control-center-center", "stats", "stats-center",
    "volume", "volume-center", "wifi", "wifi-center",
}
# Bundled widget names from OmniWM's ShellDefault/widgets, not the local install.
DEFAULT_WIDGETS = {
    "active-window", "app-menu", "apple-menu", "battery", "battery-details",
    "bluetooth", "calendar", "clock", "command-palette", "control-center",
    "effects-lab", "focus-ribbon", "hidden-bar", "hidden-bar-menu", "input-source",
    "launcher", "media", "notifications", "omniwm", "privacy", "scratchpads",
    "stats", "status-item", "system-stats", "volume", "weather", "wifi",
    "wifi-networks", "workspaces", "world-clock",
}
LABELS = (
    "com.asmvik.yabai",
    "com.koekeishiya.yabai",
    "com.koekeishiya.skhd",
    "homebrew.mxcl.sketchybar",
    "com.felixkratz.sketchybar",
)


class ImportsTest(unittest.TestCase):
    def test_only_window_manager_import_is_replaced(self):
        flake = (ROOT / "flake.nix").read_text()
        imports = re.findall(r"^\s*(\./[\w-]+\.nix)\s*(?:#.*)?$", flake, re.M)
        self.assertEqual(imports, [
            "./nushell.nix", "./ghostty.nix", "./alacritty.nix", "./zed.nix",
            "./television.nix", "./wezterm.nix", "./kitty.nix", "./zellij.nix",
            "./tmux.nix", "./tmux-agents.nix", "./pi-kali.nix", "./fish.nix",
            "./starship.nix", "./nvim.nix", "./zsh.nix", "./oil-scripts.nix",
            "./opencode.nix", "./claude.nix", "./engram.nix", "./herdr.nix",
            "./omniwm.nix", "./gentle-shell.nix", "./rex.nix",
            "./raycast.nix",
        ])
        self.assertTrue((ROOT / "omniwm.nix").is_file())


class ShellWidgetsTest(unittest.TestCase):
    def test_profile_widgets_do_not_shadow_defaults_or_retain_retired_copies(self):
        names = {path.name for path in PROFILE_WIDGETS.iterdir() if path.is_dir()}
        self.assertEqual(names & (DEFAULT_WIDGETS | RETIRED_WIDGETS), set())

    def test_bar_lanes_name_only_existing_profile_widgets(self):
        config = (SHELL / "shell.luau").read_text()
        for lane in ("leading", "center", "trailing"):
            with self.subTest(lane=lane):
                entries = re.search(rf"\b{lane}\s*=\s*\{{([^}}]*)\}}", config).group(1)
                names = re.findall(r'"([\w-]+)"', entries)
                self.assertTrue(names)
                for name in names:
                    self.assertTrue(name.startswith("night-"), name)
                    self.assertTrue((PROFILE_WIDGETS / name / "init.luau").is_file(), name)

    def test_every_profile_widget_guards_its_render(self):
        entries = sorted(PROFILE_WIDGETS.glob("*/init.luau"))
        self.assertTrue(entries)
        unguarded = [path.parent.name for path in entries
                     if not re.search(r"\brender\s*=\s*guard\.render\(", path.read_text())]
        self.assertEqual(unguarded, [])

    @unittest.skipUnless(shutil.which("luau"), "standalone Luau CLI unavailable")
    def test_guard_contains_errors_raised_by_the_fallbacks_themselves(self):
        script = """
local function fail() error("injected failure") end
local ui = { symbol = fail, text = fail, row = fail, box = function(props) return props end }
local function require(_) return { isMainBar = function() return true end } end
local guard = (function()
%s
end)()
assert(type(guard.render("render", false, { symbol = "wifi", draw = fail })({})) == "table")
assert(type(guard.popout("popout", { popout = fail })({})) == "table")
""" % (SHELL / "gentleman/lib/guard.luau").read_text()
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "guard.luau"
            path.write_text(script)
            result = subprocess.run(["luau", str(path)], capture_output=True, text=True, check=False)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_widgets_do_not_use_the_l10n_helper_removed_in_omniwm_0_9_7(self):
        # A widget calling a missing API draws a warning sign, and OmniWM then
        # falls back to its own unthemed widget on every monitor.
        users = [str(path.relative_to(CONFIG)) for path in sorted((CONFIG / "shell").rglob("*.luau"))
                 if "omniwm.l10n" in path.read_text()]
        self.assertEqual(users, [])


class QuotaFetchTest(unittest.TestCase):
    NOW = 1_700_000_000
    OLD_SNAPSHOT = '\n{"fetched_at":1600000000,"windows":{"five_hour":{"used":13,"resets_at":null}}}\n'

    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="omniwm quota fetch ; ")
        self.addCleanup(temp.cleanup)
        root = Path(temp.name)
        self.bin = root / "bin"
        self.bin.mkdir()
        home = root / "home"
        home.mkdir()
        self.cache = root / "cache" / "omniwm"
        self.cache.mkdir(parents=True)
        self.state = root / "stubs"
        self.state.mkdir()
        (self.state / "events").touch()
        self.script = root / "ai-quota-fetch.sh"
        shutil.copyfile(CONFIG / "scripts/ai-quota-fetch.sh", self.script)
        jq = shutil.which("jq")
        self.assertIsNotNone(jq, "quota fetch tests require jq")
        (self.bin / "jq").symlink_to(os.path.abspath(jq))
        self.env = {
            "HOME": str(home),
            "XDG_CACHE_HOME": str(self.cache.parent),
            "AI_QUOTA_NOW": str(self.NOW),
            "AI_QUOTA_CODEX_AUTH": str(root / "codex.json"),
            "AI_QUOTA_OPENCODE_AUTH": str(root / "opencode.json"),
            "PATH": f"{self.bin}:/usr/bin:/bin",
            "STUB_STATE": str(self.state),
        }
        self.stub("date", f"printf '%s\\n' '{self.NOW + 2}'")
        self.stub("security", r'''[ "$*" = 'find-generic-password -s Claude Code-credentials -w' ] || exit 91
printf 'security\n' >> "$STUB_STATE/events"
if [ -e "$STUB_STATE/renewed" ]; then
  printf '{"claudeAiOauth":{"accessToken":"fixture-renewed","expiresAt":%s}}\n' "$(( (AI_QUOTA_NOW + 60) * 1000 ))"
else
  printf '{"claudeAiOauth":{"accessToken":"fixture-initial","expiresAt":%s}}\n' "$STUB_EXPIRES"
fi''')
        self.stub("claude", r'''case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) exit 92 ;; esac
[ /dev/stdin -ef /dev/null ] || exit 93
if [ "$#" -eq 9 ] && [ "$1" = -p ] && [ "$2" = 'Reply with just: ok' ] && [ "$3 $4 $5" = '--model haiku --tools' ] && [ -z "$6" ] \
   && [ "${*:7}" = '--strict-mcp-config --no-session-persistence --disable-slash-commands' ]; then
  printf 'claude request\n' >> "$STUB_STATE/events"
  printf 'ok\n'
  if [ "$STUB_CLAUDE" = renew-on-request ]; then touch "$STUB_STATE/renewed"; fi
  exit 0
fi
[ "$#" -eq 3 ] && [ "$*" = 'auth status --json' ] || exit 91
printf 'claude\n' >> "$STUB_STATE/events"
printf 'mock CLI stdout\n'
printf 'mock CLI stderr\n' >&2
if [ "$STUB_CLAUDE" = hang ]; then exec /bin/sleep 120; fi
if [ "$STUB_CLAUDE" = exit-with-child ]; then
  /bin/sleep 10 &
  printf '%s\n' "$!" > "$STUB_STATE/claude-child"
  exit 1
fi
if [ "$STUB_CLAUDE" = renew ]; then touch "$STUB_STATE/renewed"; fi''')
        lookup = subprocess.run(["/bin/bash", "-c", "command -v claude"], env=self.env,
                                text=True, capture_output=True, check=False)
        self.assertEqual((lookup.returncode, lookup.stdout, lookup.stderr),
                         (0, f"{self.bin / 'claude'}\n", ""))
        self.stub("curl", r'''[ "$1 $2 $3" = '--disable --config -' ] || exit 91
case "$*" in *fixture-*) exit 92 ;; esac
output=
while [ "$#" -gt 1 ]; do
  if [ "$1" = --output ]; then output="$2"; shift; fi
  shift
done
IFS= read -r auth
case "$1" in
  'https://api.anthropic.com/api/oauth/usage?cedar_ember=1')
    case "$auth" in
      'header = "Authorization: Bearer fixture-initial"') variant=initial ;;
      'header = "Authorization: Bearer fixture-renewed"') variant=renewed ;;
      *) exit 93 ;;
    esac
    IFS= read -r header
    [ "$header" = 'header = "anthropic-beta: oauth-2025-04-20"' ] || exit 94
    body='{"five_hour":{"utilization":42,"resets_at":1700000100}}' ;;
  https://chatgpt.com/backend-api/wham/usage)
    [ "$auth" = 'header = "Authorization: Bearer fixture-codex"' ] || exit 95
    IFS= read -r header
    [ "$header" = 'header = "ChatGPT-Account-Id: fixture-account"' ] || exit 96
    variant=openai ;;
  https://opencode.ai/zen/go/v1/usage)
    [ "$auth" = 'header = "Authorization: Bearer fixture-opencode"' ] || exit 97
    variant=opencode-go ;;
  *) exit 98 ;;
esac
printf 'curl %s\n' "$variant" >> "$STUB_STATE/events"
code="$STUB_FIRST_CODE"
if [ -e "$STUB_STATE/requested" ]; then code="$STUB_SECOND_CODE"; fi
touch "$STUB_STATE/requested"
if [ "$code" = 200 ]; then printf '%s' "$body" > "$output"; else printf '{}' > "$output"; fi
printf '%s' "$code"''')

    def stub(self, name, script):
        path = self.bin / name
        path.write_text("#!/bin/bash\nset -u\n" + script + "\n")
        path.chmod(0o755)

    def assert_fetch(self, events, *, provider="claude", expired=False, auth_failure=False,
                     claude="renew", first=200, second=200):
        snapshot = self.cache / f"ai_quota_{provider}.json"
        snapshot.write_text(self.OLD_SNAPSHOT)
        result = subprocess.run(
            ["/bin/bash", str(self.script), provider],
            env=dict(self.env, STUB_EXPIRES=str((self.NOW + (0 if expired else 60)) * 1000),
                     STUB_CLAUDE=claude, STUB_FIRST_CODE=str(first), STUB_SECOND_CODE=str(second)),
            text=True, capture_output=True, check=False, timeout=30,
        )
        self.assertEqual((result.stdout, result.stderr), ("", ""))
        self.assertEqual((self.state / "events").read_text().splitlines(), events)
        self.assertEqual(result.returncode, 1 if auth_failure else 0)
        status = self.cache / f"ai_quota_{provider}.fetch"
        self.assertEqual(json.loads(status.read_text()), {
            "attempted_at": self.NOW, "status": "auth" if auth_failure else "ok",
        })
        if auth_failure:
            self.assertEqual(snapshot.read_text(), self.OLD_SNAPSHOT)
        else:
            self.assertEqual(json.loads(snapshot.read_text()), {
                "fetched_at": self.NOW, "windows": {"five_hour": {"used": 42, "resets_at": 1700000100}},
            })

    def test_expired_claude_token_is_reloaded_before_usage(self):
        self.assert_fetch(["security", "claude", "security", "curl renewed"], expired=True)

    def test_renewal_prefers_native_claude_over_older_one_earlier_in_path(self):
        # OmniWM starts with PATH=/usr/bin:/bin:..., so /opt/homebrew/bin (often a stale
        # cask whose `auth status` doesn't persist the refresh) wins over ~/.local/bin.
        native = Path(self.env["HOME"]) / ".local/bin"
        native.mkdir(parents=True)
        (self.bin / "claude").rename(native / "claude")
        self.stub("claude", 'printf "stale claude\\n" >> "$STUB_STATE/events"')
        self.assert_fetch(["security", "claude", "security", "curl renewed"], expired=True)

    def test_status_that_leaves_token_expired_falls_back_to_a_request(self):
        # `claude auth status` stopped renewing an expired token; a real request does.
        self.assert_fetch(["security", "claude", "security", "claude request", "security",
                           "curl renewed"], expired=True, claude="renew-on-request")

    def test_claude_401_with_unchanged_token_falls_back_to_a_request(self):
        self.assert_fetch(["security", "curl initial", "claude", "security", "claude request",
                           "security", "curl renewed"], first=401, claude="renew-on-request")

    def test_relative_path_claude_survives_neutral_working_directory(self):
        cwd = self.bin.parent
        name = f"omniwm-relative-stub-{cwd.name.rsplit(None, 1)[-1]}"
        relative = cwd / name
        relative.mkdir()
        (self.bin / "claude").rename(relative / "claude")
        self.assertFalse((Path("/") / name / "claude").exists())
        env = dict(self.env, PATH=f"{name}:{self.env['PATH']}",
                   STUB_EXPIRES=str(self.NOW * 1000), STUB_CLAUDE="renew",
                   STUB_FIRST_CODE="200", STUB_SECOND_CODE="200")
        lookup = subprocess.run(["/bin/bash", "-c", "type -P claude"],
                                cwd=cwd, env=env, capture_output=True, check=False)
        self.assertEqual((lookup.returncode, lookup.stdout, lookup.stderr),
                         (0, f"{name}/claude\n".encode(), b""))
        result = subprocess.run(["/bin/bash", str(self.script), "claude"],
                                cwd=cwd, env=env, capture_output=True, timeout=10)
        events = (self.state / "events").read_text().splitlines()
        self.assertEqual((result.returncode, result.stdout, result.stderr, events),
                         (0, b"", b"", ["security", "claude", "security", "curl renewed"]))

    def test_no_renewal_after_401_preserves_snapshot_without_looping(self):
        self.assert_fetch(["security", "curl initial", "claude", "security",
                           "claude request", "security", "curl initial"],
                          first=401, second=401, claude="no-renewal", auth_failure=True)

    def test_still_expired_claude_token_is_not_sent_to_usage(self):
        self.assert_fetch(["security", "claude", "security", "claude request", "security"], expired=True,
                          claude="no-renewal", auth_failure=True)

    def test_claude_401_reloads_credentials_and_retries_usage(self):
        self.assert_fetch(["security", "curl initial", "claude", "security", "curl renewed"], first=401)

    def test_second_claude_401_preserves_snapshot_without_retrying_again(self):
        self.assert_fetch(["security", "curl initial", "claude", "security", "curl renewed"],
                          first=401, second=401, auth_failure=True)

    def test_claude_401_after_expiry_recovery_does_not_trigger_another_renewal(self):
        self.assert_fetch(["security", "claude", "security", "curl renewed"], expired=True,
                          first=401, auth_failure=True)

    def test_claude_renewal_is_bounded_when_cli_hangs(self):
        self.assert_fetch(["security", "claude", "security", "claude request", "security"],
                          expired=True, claude="hang", auth_failure=True)

    def test_claude_renewal_cleans_up_a_child_left_in_its_process_group(self):
        self.assert_fetch(["security", "claude", "security", "claude request", "security"],
                          expired=True, claude="exit-with-child", auth_failure=True)
        pid = int((self.state / "claude-child").read_text())
        child = subprocess.run(["ps", "-o", "stat=", "-p", str(pid)], env=self.env,
                               text=True, capture_output=True, check=False)
        self.assertTrue(child.returncode == 1 or child.stdout.lstrip().startswith("Z"),
                        "Claude left a running child in its process group")

    def test_retry_skips_token_that_expired_during_renewal(self):
        self.stub("date", r'''
if [ -e "$STUB_STATE/late" ]; then printf '1700000002\n'
else printf '1700000000\n'; fi''')
        self.stub("claude", r'''
printf 'claude\n' >> "$STUB_STATE/events"
touch "$STUB_STATE/late"
exit 1''')
        snapshot = self.cache / "ai_quota_claude.json"
        snapshot.write_bytes(self.OLD_SNAPSHOT.encode())
        env = dict(self.env, STUB_EXPIRES=str((self.NOW + 1) * 1000),
                   STUB_FIRST_CODE="401", STUB_SECOND_CODE="401")
        env.pop("AI_QUOTA_NOW")
        result = subprocess.run(
            ["/bin/bash", str(self.script), "claude"], env=env,
            capture_output=True, timeout=30,
        )
        self.assertEqual((result.returncode, result.stdout, result.stderr), (1, b"", b""))
        self.assertEqual((self.state / "events").read_text().splitlines(),
                         ["security", "curl initial", "claude", "security", "claude", "security"])
        self.assertEqual(snapshot.read_bytes(), self.OLD_SNAPSHOT.encode())
        self.assertEqual(json.loads((self.cache / "ai_quota_claude.fetch").read_text())
                         ["status"], "auth")

    def test_shell_trace_does_not_emit_replacement_bearer(self):
        result = subprocess.run(
            ["/bin/bash", "-x", str(self.script), "claude"],
            env=dict(self.env, STUB_EXPIRES=str((self.NOW + 60) * 1000),
                     STUB_CLAUDE="renew", STUB_FIRST_CODE="401",
                     STUB_SECOND_CODE="401"),
            capture_output=True, timeout=30,
        )
        self.assertEqual(result.returncode, 1)
        self.assertIn("curl renewed", (self.state / "events").read_text().splitlines())
        self.assertFalse(b"fixture-renewed" in result.stderr,
                         "shell trace emitted the replacement bearer")

    def test_shell_trace_omits_initial_bearer_but_resumes_after_curl(self):
        result = subprocess.run(
            ["/bin/bash", "-x", str(self.script), "claude"],
            env=dict(self.env, STUB_EXPIRES=str((self.NOW + 60) * 1000),
                     STUB_FIRST_CODE="200"), capture_output=True, timeout=30,
        )
        self.assertEqual((result.returncode, result.stdout), (0, b""))
        self.assertEqual((self.state / "events").read_text().splitlines(), ["security", "curl initial"])
        self.assertFalse(b"fixture-initial" in result.stderr, "shell trace emitted the initial bearer")
        self.assertIn(b"+ record_status ok\n", result.stderr)

    def test_stale_lock_uses_gnu_stat_without_parsing_filesystem_info(self):
        lock = self.cache / "ai_quota_claude.lock"
        lock.mkdir()
        self.stub("stat", r'''
case "$1 $2" in
  '-c %Y') printf '1699999880\n' ;;
  '-f %m') printf '  File: "%s"\n    ID: 123\n' "$3"; exit 1 ;;
  *) exit 91 ;;
esac''')
        self.assert_fetch(["security", "curl initial"])
        self.assertFalse(lock.exists())

    def test_stale_lock_falls_back_to_bsd_stat_when_gnu_output_is_multiline(self):
        lock = self.cache / "ai_quota_claude.lock"
        lock.mkdir()
        self.stub("stat", r'''
case "$1 $2" in
  '-c %Y') printf '1699999880\n123\n' ;;
  '-f %m') printf '1699999880\n' ;;
  *) exit 91 ;;
esac''')
        self.assert_fetch(["security", "curl initial"])
        self.assertFalse(lock.exists())

    def test_lock_with_unparseable_age_is_not_removed(self):
        lock = self.cache / "ai_quota_claude.lock"
        lock.mkdir()
        snapshot = self.cache / "ai_quota_claude.json"
        snapshot.write_text(self.OLD_SNAPSHOT)
        status = self.cache / "ai_quota_claude.fetch"
        old_status = '{"attempted_at":1600000000,"status":"ok"}\n'
        status.write_text(old_status)
        self.stub("stat", r'''printf 'File: "%s"\n1699999880\n' "$3"''')
        result = subprocess.run(["/bin/bash", str(self.script), "claude"], env=self.env,
                                capture_output=True, timeout=30)
        self.assertEqual((result.returncode, result.stdout, result.stderr), (0, b"", b""))
        self.assertEqual((self.state / "events").read_text(), "")
        self.assertTrue(lock.is_dir())
        self.assertEqual(snapshot.read_text(), self.OLD_SNAPSHOT)
        self.assertEqual(status.read_text(), old_status)

    def test_valid_claude_token_skips_renewal(self):
        self.assert_fetch(["security", "curl initial"])

    def test_openai_401_keeps_previous_snapshot_without_claude_renewal(self):
        Path(self.env["AI_QUOTA_CODEX_AUTH"]).write_text(json.dumps({
            "tokens": {"access_token": "fixture-codex", "account_id": "fixture-account"},
        }))
        self.assert_fetch(["curl openai"], provider="openai", first=401, auth_failure=True)

    def test_opencode_go_401_keeps_previous_snapshot_without_claude_renewal(self):
        Path(self.env["AI_QUOTA_OPENCODE_AUTH"]).write_text(json.dumps({
            "opencode-go": {"type": "api", "key": "fixture-opencode"},
        }))
        self.assert_fetch(["curl opencode-go"], provider="opencode-go", first=401, auth_failure=True)

    def test_non_claude_reclaims_lock_at_90_seconds(self):
        self.stub("stat", f"printf '%s\\n' '{self.NOW + 2 - 90}'")
        for provider, auth_var, credentials in (
            ("openai", "AI_QUOTA_CODEX_AUTH",
             {"tokens": {"access_token": "fixture-codex", "account_id": "fixture-account"}}),
            ("opencode-go", "AI_QUOTA_OPENCODE_AUTH",
             {"opencode-go": {"type": "api", "key": "fixture-opencode"}}),
        ):
            with self.subTest(provider=provider):
                (self.state / "events").write_bytes(b"")
                (self.state / "requested").unlink(missing_ok=True)
                Path(self.env[auth_var]).write_text(json.dumps(credentials))
                lock = self.cache / f"ai_quota_{provider}.lock"
                lock.mkdir()
                self.assert_fetch(
                    [f"curl {provider}"], provider=provider, first=401, auth_failure=True,
                )
                self.assertFalse(lock.exists())

    def test_claude_lock_retained_at_70_and_reclaimed_at_121_seconds(self):
        lock = self.cache / "ai_quota_claude.lock"
        lock.mkdir()
        self.stub("stat", f"printf '%s\\n' '{self.NOW + 2 - 70}'")
        result = subprocess.run(
            ["/bin/bash", str(self.script), "claude"],
            env=self.env, capture_output=True, timeout=5,
        )
        self.assertEqual((result.returncode, result.stdout, result.stderr), (0, b"", b""))
        self.assertTrue(lock.is_dir())
        self.assertEqual((self.state / "events").read_bytes(), b"")

        self.stub("stat", f"printf '%s\\n' '{self.NOW + 2 - 121}'")
        self.assert_fetch(["security", "curl initial"])
        self.assertFalse(lock.exists())

    def test_real_gnu_stat_keeps_lock_at_120_seconds(self):
        stat = shutil.which("gstat") or shutil.which("stat")
        if not stat or "GNU coreutils" not in subprocess.run(
            [stat, "--version"], capture_output=True, text=True, check=False,
        ).stdout:
            self.skipTest("GNU stat unavailable")
        (self.bin / "stat").symlink_to(stat)
        lock = self.cache / "ai_quota_claude.lock"
        lock.mkdir()
        mtime = self.NOW + 2 - 120  # setUp's date stub returns NOW + 2
        os.utime(lock, (mtime, mtime))
        result = subprocess.run(
            ["/bin/bash", str(self.script), "claude"],
            env=self.env, capture_output=True, timeout=5,
        )
        self.assertEqual((result.returncode, result.stdout, result.stderr), (0, b"", b""))
        self.assertTrue(lock.is_dir())
        self.assertEqual((self.state / "events").read_bytes(), b"")

class QuotaSummaryTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="omniwm quota test ; ")
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.cache = self.root / "omniwm"
        self.cache.mkdir()
        self.log = self.root / "fetch.log"
        self.summary = self.root / "ai-quota.sh"
        # Run the actual summary next to a fake fetcher, never the credential reader.
        original = CONFIG / "scripts/ai-quota.sh"
        self.assertTrue(original.is_file(), f"missing summary script: {original}")
        shutil.copyfile(original, self.summary)
        (self.root / "ai-quota-fetch.sh").write_text(
            'printf "%s\\n" "$*" >> "$FETCH_LOG"\n'
            'printf "fetcher stdout is not a summary\\n"\n'
            '[ "$1" != openai ]\n'
        )

    def snapshot(self, provider, *, fetched_at: int | None = 123, **windows):
        path = self.cache / f"ai_quota_{provider}.json"
        path.write_text(json.dumps({"fetched_at": fetched_at, "windows": windows}))

    def fetch_status(self, provider, status, attempted_at=150):
        path = self.cache / f"ai_quota_{provider}.fetch"
        path.write_text(json.dumps({"attempted_at": attempted_at, "status": status}))

    def summarize(self, *args, now=200):
        env = {"HOME": str(self.root), "XDG_CACHE_HOME": str(self.root),
               "FETCH_LOG": str(self.log), "PATH": os.environ.get("PATH", os.defpath),
               "AI_QUOTA_NOW": str(now)}
        result = subprocess.run(["/bin/bash", str(self.summary), *args], env=env,
                                text=True, capture_output=True, check=False)
        self.assertEqual(result.returncode, 0, result.stderr)
        suffix = " --force" if args else ""
        self.assertCountEqual(self.log.read_text().splitlines(),
                              [provider + suffix for provider in ("claude", "openai", "opencode-go")])
        self.assertIn("openai", result.stderr)
        return result.stdout

    def test_summarizes_quota_and_timestamps_even_when_one_fetch_fails(self):
        self.snapshot("claude", seven_day={"used": 40, "resets_at": None},
                      five_hour={"used": 12.8, "resets_at": 18000})
        self.snapshot("openai", fetched_at=120, five_hour={"used": 8},
                      seven_day={"used": 22, "resets_at": 604800})
        self.snapshot("opencode-go", five_hour={"used": 30},
                      monthly={"used": 5, "resets_at": 2592000}, seven_day={"used": 50})
        self.assertEqual(self.summarize(),
                         "claude five_hour 12 18000\nclaude seven_day 40 -\nclaude fetched_at 123\n"
                         "openai five_hour 8 -\nopenai seven_day 22 604800\nopenai fetched_at 120\n"
                         "opencode-go five_hour 30 -\nopencode-go seven_day 50 -\nopencode-go monthly 5 2592000\n"
                         "opencode-go fetched_at 123\n")

    def test_force_skips_missing_providers_and_unusable_windows(self):
        self.snapshot("claude", five_hour={"used": 0})
        self.snapshot("opencode-go", fetched_at=None, five_hour={"used": "8"},
                      monthly={"used": 100, "resets_at": "bad"})
        self.assertEqual(self.summarize("--force"),
                         "claude five_hour 0 -\nclaude fetched_at 123\nopencode-go monthly 100 -\n"
                         "opencode-go stale old\n")

    def test_old_snapshot_is_stale_with_the_last_fetch_failure(self):
        self.snapshot("claude", five_hour={"used": 26})
        self.fetch_status("claude", "auth", attempted_at=1100)
        self.snapshot("openai", five_hour={"used": 8})
        self.fetch_status("openai", "network", attempted_at=1100)
        self.snapshot("opencode-go", five_hour={"used": 30})
        self.fetch_status("opencode-go", "ok")
        # 123 + 900 is the last fresh second; one later the data is stale.
        self.assertEqual(self.summarize(now=1024),
                         "claude five_hour 26 -\nclaude fetched_at 123\nclaude stale auth\n"
                         "openai five_hour 8 -\nopenai fetched_at 123\nopenai stale network\n"
                         "opencode-go five_hour 30 -\nopencode-go fetched_at 123\nopencode-go stale old\n")

    def test_recent_snapshot_is_not_stale_even_after_a_failed_fetch(self):
        self.snapshot("claude", five_hour={"used": 26})
        self.fetch_status("claude", "rate_limit")
        self.assertEqual(self.summarize(now=1023), "claude five_hour 26 -\nclaude fetched_at 123\n")

    def test_unknown_or_unreadable_status_is_reported_as_old(self):
        self.snapshot("claude", five_hour={"used": 26})
        (self.cache / "ai_quota_claude.fetch").write_text("not json")
        self.snapshot("openai", five_hour={"used": 8})
        self.fetch_status("openai", "bad status; rm")
        self.snapshot("opencode-go", fetched_at=None, five_hour={"used": 30})
        self.assertEqual(self.summarize(now=5000),
                         "claude five_hour 26 -\nclaude fetched_at 123\nclaude stale old\n"
                         "openai five_hour 8 -\nopenai fetched_at 123\nopenai stale old\n"
                         "opencode-go five_hour 30 -\nopencode-go stale old\n")

    def test_malformed_fetch_status_does_not_supply_a_reason(self):
        self.snapshot("claude", five_hour={"used": 96})
        (self.cache / "ai_quota_claude.fetch").write_text('{"status":"auth"}\n{')
        self.assertEqual(self.summarize(now=1024),
                         "claude five_hour 96 -\nclaude fetched_at 123\nclaude stale old\n")

    def test_zero_padded_clock_is_decimal(self):
        self.snapshot("claude", five_hour={"used": 96})
        self.fetch_status("claude", "auth")
        for now in ("00001024", "00001028"):
            with self.subTest(now=now):
                self.log.write_text("")
                self.assertEqual(self.summarize(now=now),
                                 "claude five_hour 96 -\nclaude fetched_at 123\nclaude stale auth\n")

    def test_staleness_describes_the_snapshot_that_was_displayed(self):
        self.snapshot("claude", five_hour={"used": 96})
        snapshot = self.cache / "ai_quota_claude.json"
        replacement = self.cache / "next.json"
        replacement.write_text('{"fetched_at":1024,"windows":{"five_hour":{"used":1}}}')
        real_jq = shutil.which("jq")
        self.assertIsNotNone(real_jq)
        # This jq replaces the snapshot right after reading it, like a concurrent fetch.
        wrapper = self.root / "jq"
        wrapper.write_text(
            '#!/bin/bash\n'
            '"$REAL_JQ" "$@" || exit "$?"\n'
            'for arg in "$@"; do\n'
            '  if [ "$arg" = "$LIVE_SNAPSHOT" ] && [ -f "$NEXT_SNAPSHOT" ]; then\n'
            '    /bin/mv -f "$NEXT_SNAPSHOT" "$LIVE_SNAPSHOT"\n'
            '    break\n'
            '  fi\n'
            'done\n'
        )
        wrapper.chmod(0o755)
        result = subprocess.run(
            ["/bin/bash", str(self.summary)],
            env={
                "HOME": str(self.root), "XDG_CACHE_HOME": str(self.root),
                "FETCH_LOG": str(self.log), "AI_QUOTA_NOW": "1024",
                "PATH": str(self.root) + os.pathsep + os.environ.get("PATH", os.defpath),
                "REAL_JQ": real_jq, "LIVE_SNAPSHOT": str(snapshot),
                "NEXT_SNAPSHOT": str(replacement),
            },
            text=True, capture_output=True, check=False,
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse(replacement.exists(), "snapshot replacement did not run")
        self.assertIn(result.stdout, {
            "claude five_hour 96 -\nclaude fetched_at 123\nclaude stale old\n",
            "claude five_hour 1 -\nclaude fetched_at 1024\n",
        })

    def test_provider_without_snapshot_reports_nothing(self):
        self.fetch_status("claude", "no_credentials")
        self.assertEqual(self.summarize(now=5000), "")


class QuotaPublicationTest(unittest.TestCase):
    def test_init_publishes_quota_timestamps(self):
        init = (CONFIG / "init.luau").read_text()
        self.assertIn('local key = "ai." .. provider .. "." .. window', init)
        self.assertIn('readings[key] = used', init)
        self.assertIn('readings[key .. ".resets"] = reset', init)
        self.assertIn('readings["ai." .. provider .. ".fetched"] = fetched', init)
        self.assertIn('omniwm.dispatch("shell", "set", key, value)', init)
        self.assertIn('readings["ai." .. provider .. ".stale"] = reason', init)
        # After a config reload the shell keeps old vars; the first refresh must
        # unset every known quota key it does not publish again.
        self.assertIn('for _, provider in { "claude", "openai", "opencode-go" } do', init)
        for suffix in ('".fetched"', '".stale"', '"." .. window', '"." .. window .. ".resets"'):
            self.assertIn(f'published["ai." .. provider .. {suffix}] = ""', init)

    def test_first_poll_reconciles_shell_vars_from_previous_config(self):
        luau = shutil.which("luau")
        if not luau:
            self.skipTest("standalone Luau CLI unavailable")

        stub = r'''
local vars = {
    ["ai.claude.stale"] = "auth",
    ["ai.claude.five_hour.resets"] = "123",
    ["ai.openai.seven_day"] = "25",
    ["other.widget"] = "keep",
}
local poll
local writes = {}
local function noop() end
local omniwm = {
    command = noop,
    on = noop,
    keymap = { set = noop },
    log = noop,
    timer = function(opts, callback)
        if opts.afterSeconds then poll = callback end
    end,
    launch = function(argv, callback)
        assert(argv[4] == "ai-quota")
        callback({ status = "exited", code = 0, stderr = "", stdout = [[
claude fetched_at 1000
claude five_hour 0 -
opencode-go monthly 100 2000
opencode-go stale network
]] })
    end,
    dispatch = function(domain, action, key, value)
        assert(domain == "shell" and writes[key] == nil, key)
        writes[key] = action
        if action == "set" then
            vars[key] = value
        else
            assert(action == "unset", action)
            vars[key] = nil
        end
    end,
}
'''
        checks = r'''
poll()
assert(vars["ai.claude.stale"] == nil)
assert(vars["ai.claude.five_hour.resets"] == nil)
assert(vars["ai.openai.seven_day"] == nil)
assert(vars["ai.claude.fetched"] == "1000")
assert(vars["ai.claude.five_hour"] == "0")
assert(vars["ai.opencode-go.monthly"] == "100")
assert(vars["ai.opencode-go.monthly.resets"] == "2000")
assert(vars["ai.opencode-go.stale"] == "network")
assert(vars["other.widget"] == "keep")
'''
        with tempfile.TemporaryDirectory() as directory:
            script = Path(directory) / "reload.luau"
            script.write_text(stub + (CONFIG / "init.luau").read_text() + checks)
            result = subprocess.run(
                [luau, str(script)], cwd=directory,
                text=True, capture_output=True, timeout=5, check=False,
            )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

class ActivationTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="omniwm test ; ")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.home = self.root / "home $HOME; with spaces"
        self.system_app = self.root / "system Applications;" / "OmniWM.app"
        self.bin = self.root / "mock bin"
        self.state = self.root / "service state"
        self.log = self.root / "commands.log"
        for path in (self.home, self.bin, self.state / "loaded", self.state / "disabled",
                     self.state / "stopped"):
            path.mkdir(parents=True)
        self.log.write_text("")
        self.settings = self.home / ".config/omniwm/settings.toml"
        self.settings.parent.mkdir(parents=True)
        self.settings.write_text("# GUI-owned sentinel\n")
        self.settings.chmod(0o640)
        self.legacy = [self.home / ".config/yabai/yabairc",
                       self.home / ".config/skhd/skhdrc",
                       self.home / ".config/sketchybar/sketchybarrc",
                       self.home / ".config/omniwm/settings.toml.backup"]
        for path in self.legacy:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("legacy sentinel\n")
        self.spaces = self.home / ".config/omniwm/nativeSpaces"
        self.spaces.write_text("spaces sentinel\n")
        (self.state / "loaded/com.example.unrelated").touch()

        self.mock("uname", r'''printf 'uname %s\n' "$*" >> "$MOCK_LOG"
case "$1" in -s) printf '%s\n' "$MOCK_OS";; -m) printf '%s\n' "$MOCK_ARCH";; *) exit 90;; esac''')
        self.mock("sw_vers", r'''printf 'sw_vers %s\n' "$*" >> "$MOCK_LOG"
[ "$1" = -productVersion ] || exit 90
printf '%s\n' "$MOCK_VERSION"''')
        self.mock("id", r'''printf 'id %s\n' "$*" >> "$MOCK_LOG"
[ "$1" = -u ] || exit 90
printf '501\n' ''')
        self.mock("brew", r'''printf 'brew %s\n' "$*" >> "$MOCK_LOG"
[ "$*" = 'install --cask omniwm' ] || exit 90
# Real brew may read stdin; under `bash -s` that would eat the rest of the script.
[ "${MOCK_BREW_READS_STDIN:-0}" != 1 ] || cat >/dev/null
if [ "$MOCK_BREW" = fail ]; then
  printf 'mock download failed\n' >&2
  exit 42
fi
if [ "$MOCK_BREW" = success ]; then mkdir -p "$MOCK_SYSTEM_APP"; fi''')
        self.mock("launchctl", r'''printf 'launchctl %s\n' "$*" >> "$MOCK_LOG"
if [ "$1" = print ] && [ "$2" = gui/501 ]; then
  [ "$MOCK_DOMAIN_FAIL" != 1 ]
  exit $?
fi
case "$2" in gui/501/*) label="${2#gui/501/}";; *) exit 90;; esac
case "$1" in
  disable)
    [ "$label" != "$MOCK_FAIL_DISABLE" ] || exit 42
    touch "$MOCK_STATE/disabled/$label";;
  print)
    [ "$label" != "$MOCK_FAIL_PRINT" ] || exit 42
    if [ -e "$MOCK_STATE/loaded/$label" ] && [ ! -e "$MOCK_STATE/stopped/$label" ]; then
      exit 0
    fi
    exit 113;;
  bootout)
    [ "$label" != "$MOCK_FAIL_BOOTOUT" ] || exit 42
    touch "$MOCK_STATE/stopped/$label";;
  *) exit 90;;
esac''')
        self.env = {
            "HOME": str(self.home),
            "PATH": str(self.bin) + ":/usr/bin:/bin",
            "MOCK_LOG": str(self.log),
            "MOCK_STATE": str(self.state),
            "MOCK_SYSTEM_APP": str(self.system_app),
            "MOCK_OS": "Darwin",
            "MOCK_ARCH": "arm64",
            "MOCK_VERSION": "26.0",
            "MOCK_BREW": "success",
            "MOCK_DOMAIN_FAIL": "0",
            "MOCK_FAIL_DISABLE": "",
            "MOCK_FAIL_PRINT": "",
            "MOCK_FAIL_BOOTOUT": "",
        }
        # Execute an exact copy from a path containing spaces and shell metacharacters.
        self.script = self.root / "repo ; $not-a-command" / "activate.sh"
        self.script.parent.mkdir()
        shutil.copyfile(ACTIVATION, self.script)

    def mock(self, name, body):
        path = self.bin / name
        path.write_text("#!/bin/bash\nset -u\n" + body + "\n")
        path.chmod(0o755)

    def activate(self, **overrides):
        env = dict(self.env, **overrides)
        return subprocess.run(["/bin/bash", str(self.script), str(self.system_app)],
                              env=env, text=True, capture_output=True, check=False)

    def preflight(self, **overrides):
        env = dict(self.env, **overrides)
        return subprocess.run(["/bin/bash", str(self.script), "--check-platform"],
                              env=env, text=True, capture_output=True, check=False)

    def evaluated_activation(self):
        nix = shutil.which("nix-instantiate")
        if not nix:
            self.skipTest("nix-instantiate is unavailable")
        expression = (
            'let dag = { entryBefore = before: data: { inherit before data; }; '
            'entryAfter = after: data: { inherit after data; }; }; '
            'in (import ./omniwm.nix { lib.hm.dag = dag; '
            'pkgs = { bash = ""; coreutils = "/usr"; }; }).home.activation'
        )
        result = subprocess.run([nix, "--eval", "--strict", "--json", "-E", expression],
                                cwd=ROOT, env=self.env, text=True, capture_output=True, check=False)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stderr, "")
        return json.loads(result.stdout)

    def assert_result(self, result, status, stdout, stderr, commands):
        self.assertEqual(result.returncode, status)
        self.assertEqual(result.stdout, stdout)
        self.assertEqual(result.stderr, stderr)
        self.assertEqual(self.log.read_text().splitlines(), commands)
        self.assertEqual(self.settings.read_text(), "# GUI-owned sentinel\n")
        self.assertEqual(self.settings.stat().st_mode & 0o777, 0o640)
        self.assertFalse(self.settings.is_symlink())
        for path in self.legacy:
            self.assertEqual(path.read_text(), "legacy sentinel\n")
        self.assertEqual(self.spaces.read_text(), "spaces sentinel\n")
        self.assertTrue((self.state / "loaded/com.example.unrelated").exists())
        self.assertFalse((self.state / "disabled/com.example.unrelated").exists())
        self.assertFalse((self.state / "stopped/com.example.unrelated").exists())

    def assert_services_unchanged(self):
        self.assertEqual(list((self.state / "disabled").iterdir()), [])
        self.assertEqual(list((self.state / "stopped").iterdir()), [])

    @staticmethod
    def platform_commands():
        return ["uname -s", "uname -m", "sw_vers -productVersion"]

    @staticmethod
    def service_commands(loaded=()):
        commands = ["id -u", "launchctl print gui/501"]
        for label in LABELS:
            commands.extend([f"launchctl disable gui/501/{label}",
                             f"launchctl print gui/501/{label}"])
            if label in loaded:
                commands.append(f"launchctl bootout gui/501/{label}")
        return commands

    def test_existing_user_app_and_configuration_are_preserved_and_repeat_is_safe(self):
        (self.home / "Applications/OmniWM.app").mkdir(parents=True)
        (self.state / "loaded" / LABELS[0]).touch()
        commands = self.platform_commands() + self.service_commands([LABELS[0]])
        self.assert_result(self.activate(), 0,
                           "OmniWM: existing app preserved.\nOmniWM: legacy startup disabled.\n",
                           "", commands)
        self.assertEqual({p.name for p in (self.state / "disabled").iterdir()}, set(LABELS))
        self.assertEqual({p.name for p in (self.state / "stopped").iterdir()}, {LABELS[0]})
        self.log.write_text("")
        self.assert_result(self.activate(), 0,
                           "OmniWM: existing app preserved.\nOmniWM: legacy startup disabled.\n",
                           "", self.platform_commands() + self.service_commands())

    def test_all_five_loaded_labels_are_unloaded_on_a_later_supported_version(self):
        (self.home / "Applications/OmniWM.app").mkdir(parents=True)
        for label in LABELS:
            (self.state / "loaded" / label).touch()
        self.assert_result(self.activate(MOCK_VERSION="27.0"), 0,
                           "OmniWM: existing app preserved.\nOmniWM: legacy startup disabled.\n",
                           "", self.platform_commands() + self.service_commands(LABELS))
        self.assertEqual({p.name for p in (self.state / "disabled").iterdir()}, set(LABELS))
        self.assertEqual({p.name for p in (self.state / "stopped").iterdir()}, set(LABELS))

    def test_existing_system_app_is_preserved_without_brew(self):
        self.system_app.mkdir(parents=True)
        self.assert_result(self.activate(), 0,
                           "OmniWM: existing app preserved.\nOmniWM: legacy startup disabled.\n",
                           "", self.platform_commands() + self.service_commands())
        self.assertTrue(self.system_app.is_dir())

    def test_missing_app_installs_cask_before_disabling_services(self):
        self.assert_result(self.activate(), 0,
                           "OmniWM: installing Homebrew cask.\nOmniWM: legacy startup disabled.\n",
                           "", self.platform_commands() + ["brew install --cask omniwm"]
                           + self.service_commands())
        self.assertTrue(self.system_app.is_dir())

    def test_home_manager_activation_survives_brew_reading_stdin(self):
        script = self.evaluated_activation()["setupOmniWM"]["data"]
        env = dict(self.env, MOCK_BREW_READS_STDIN="1")
        env.pop("DRY_RUN_CMD", None)
        # The activation snippet hardcodes /Applications; point it at the mock app.
        script = script.replace('${1:-/Applications/OmniWM.app}', str(self.system_app))
        result = subprocess.run(["/bin/bash", "-e", "-c", script], env=env,
                                text=True, capture_output=True, check=False)
        self.assert_result(result, 0,
                           "OmniWM: installing Homebrew cask.\nOmniWM: legacy startup disabled.\n",
                           "", self.platform_commands() + ["brew install --cask omniwm"]
                           + self.service_commands())
        self.assertEqual({p.name for p in (self.state / "disabled").iterdir()}, set(LABELS))

    def test_home_manager_activation_wiring_and_dry_run(self):
        activation = self.evaluated_activation()
        self.assertEqual(activation["checkOmniWM"]["before"], ["writeBoundary"])
        self.assertEqual(activation["setupOmniWM"]["after"], ["linkGeneration"])
        guard = subprocess.run(["/bin/bash", "-e", "-c", activation["checkOmniWM"]["data"]],
                               env=dict(self.env, MOCK_ARCH="x86_64"),
                               text=True, capture_output=True, check=False)
        self.assert_result(guard, 1, "",
                           "OmniWM requires Apple Silicon and macOS 26 or later.\n",
                           ["uname -s", "uname -m"])
        self.assert_services_unchanged()
        self.log.write_text("")
        (self.home / "Applications/OmniWM.app").mkdir(parents=True)
        script = activation["setupOmniWM"]["data"]
        dry_run = subprocess.run(["/bin/bash", "-e", "-c", script],
                                 env=dict(self.env, DRY_RUN_CMD="echo"),
                                 text=True, capture_output=True, check=False)
        self.assert_result(dry_run, 0, "", "", [])
        self.assert_services_unchanged()
        actual = subprocess.run(["/bin/bash", "-e", "-c", script],
                                env=self.env, text=True, capture_output=True, check=False)
        self.assert_result(actual, 0,
                           "OmniWM: existing app preserved.\nOmniWM: legacy startup disabled.\n",
                           "", self.platform_commands() + self.service_commands())

    def test_home_manager_copies_writable_config_and_binds_notification_center(self):
        activation = self.evaluated_activation()["installOmniWMConfig"]
        self.assertEqual(activation["after"], ["setupOmniWM"])
        script = activation["data"]
        hotkey = ('<dict><key>enabled</key><true/><key>value</key><dict>'
                  '<key>parameters</key><array><integer>110</integer><integer>45</integer>'
                  '<integer>786432</integer></array><key>type</key><string>standard</string>'
                  '</dict></dict>')
        defaults = "/usr/bin/defaults"
        activate_settings = ("/System/Library/PrivateFrameworks/SystemAdministration.framework"
                             "/Resources/activateSettings")
        self.assertIn(f'{defaults} write com.apple.symbolichotkeys AppleSymbolicHotKeys '
                      f'-dict-add 163 "{hotkey}"', script)
        self.assertIn(f"{activate_settings} -u 2>/dev/null || true", script)
        self.mock("defaults", '''printf 'defaults %s\\n' "$*" >> "$MOCK_LOG"''')
        self.mock("activateSettings", '''printf 'activateSettings %s\\n' "$*" >> "$MOCK_LOG"
exit 1''')
        script = script.replace(defaults, "defaults").replace(activate_settings, "activateSettings")
        script = script.replace("/usr/bin/rm", "/bin/rm")
        # Read-only evaluation computes the store path without importing the tree.
        script, sources = re.subn(r'(copyOmniWMConfig )"/nix/store/[^"]+-omniwm"',
                                  lambda match: match[1] + shlex.quote(str(CONFIG)), script)
        self.assertEqual(sources, 1)

        target = self.settings.parent
        sentinel = target / "shell/default/sentinel"
        sentinel.parent.mkdir(parents=True)
        sentinel.write_bytes(b"app-owned file\n")
        settings = target / "settings.luau"
        settings.write_bytes(b"app changes\n")
        settings.chmod(0o444)
        widgets = target / "shell/gentleman/widgets"
        for name in sorted(RETIRED_WIDGETS | {"volume-local"}):
            folder = widgets / name
            folder.mkdir(parents=True)
            (folder / "init.luau").write_text("-- pre-existing widget\n")
        # Only repo-installed files are retired: user files, a plain file and a
        # linked folder with a retired name must survive.
        (widgets / "wifi/notes.txt").write_text("user notes\n")
        shutil.rmtree(widgets / "stats")
        (widgets / "stats").write_text("user file\n")
        shared = self.root / "shared volume"
        shutil.move(widgets / "volume", shared)
        (widgets / "volume").symlink_to(shared, target_is_directory=True)
        upstream_volume = target / "shell/default/widgets/volume/init.luau"
        upstream_volume.parent.mkdir(parents=True)
        upstream_volume.write_text("-- OmniWM-owned widget\n")

        def run_config(**overrides):
            result = subprocess.run(["/bin/bash", "-e", "-c", script],
                                    env=dict(self.env, **overrides), text=True,
                                    capture_output=True, check=False)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(result.stdout, "")
            self.assertEqual(result.stderr, "")

        run_config(DRY_RUN_CMD="echo")
        self.assertEqual(settings.read_bytes(), b"app changes\n")
        self.assertFalse((target / "shell/shell.luau").exists())
        self.assertEqual(self.log.read_text(), "")
        self.assertEqual({path.name for path in widgets.iterdir()}, RETIRED_WIDGETS | {"volume-local"})

        run_config()
        self.assertEqual(self.log.read_text().splitlines(), [
            "defaults write com.apple.AppleMultitouchTrackpad TrackpadThreeFingerHorizSwipeGesture -int 0",
            "defaults write com.apple.AppleMultitouchTrackpad TrackpadFourFingerHorizSwipeGesture -int 0",
            "defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadThreeFingerHorizSwipeGesture -int 0",
            "defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadFourFingerHorizSwipeGesture -int 0",
            f"defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 163 {hotkey}",
            "activateSettings -u",
        ])
        self.assertEqual(sentinel.read_bytes(), b"app-owned file\n")
        self.assertEqual(upstream_volume.read_text(), "-- OmniWM-owned widget\n")
        self.assertEqual((widgets / "volume-local/init.luau").read_text(), "-- pre-existing widget\n")
        self.assertEqual(RETIRED_WIDGETS & {path.name for path in widgets.iterdir()}, {"wifi", "stats", "volume"})
        self.assertEqual([path.name for path in (widgets / "wifi").iterdir()], ["notes.txt"])
        self.assertEqual((widgets / "stats").read_text(), "user file\n")
        self.assertEqual((shared / "init.luau").read_text(), "-- pre-existing widget\n")
        self.assertEqual(self.settings.read_text(), "# GUI-owned sentinel\n")
        # Retired copies are intentionally absent from the installed manifest.
        retired_paths = {Path("shell/gentleman/widgets") / name for name in RETIRED_WIDGETS}
        files = {path.relative_to(CONFIG) for path in CONFIG.rglob("*")
                 if path.is_file() and path.relative_to(CONFIG).parent not in retired_paths}
        self.assertLessEqual({Path(p) for p in (
            "init.luau", "settings.luau", "shell/shell.luau", "shell/gentleman/lib/night.luau",
            "shell/gentleman/lib/look.luau", "shell/gentleman/themes/gentleman-blue.luau",
            "shell/gentleman/widgets/night-clock/init.luau",
            "shell/gentleman/widgets/night-clock-center/init.luau",
            "shell/gentleman/widgets/night-ai/init.luau",
            "shell/gentleman/widgets/night-ai-center/init.luau",
            "scripts/ai-quota.sh", "scripts/ai-quota-fetch.sh",
        )}, files)
        for script_name in ("ai-quota.sh", "ai-quota-fetch.sh"):
            self.assertTrue((target / "scripts" / script_name).stat().st_mode & stat.S_IXUSR)
        init = (target / "init.luau").read_text()
        self.assertRegex(init, r"omniwm\.timer\(\{\s*everySeconds\s*=\s*300\s*\}")
        self.assertRegex(init, r"omniwm\.timer\(\{\s*afterSeconds\s*=\s*\d+\s*\}")
        self.assertRegex(init, r'omniwm\.command\("refresh-ai-quota",[^}]+fromWidgets\s*=\s*true')
        for path in sorted(files):
            with self.subTest(path=path):
                installed = target / path
                self.assertFalse(installed.is_symlink())
                self.assertEqual(installed.read_bytes(), (CONFIG / path).read_bytes())
                self.assertTrue(installed.stat().st_mode & stat.S_IWUSR)

    def test_preflight_rejects_unsupported_platform_before_any_changes(self):
        self.assert_result(self.preflight(), 0, "", "", self.platform_commands())
        self.assert_services_unchanged()
        self.log.write_text("")
        self.assert_result(self.preflight(MOCK_ARCH="x86_64"), 1, "",
                           "OmniWM requires Apple Silicon and macOS 26 or later.\n",
                           ["uname -s", "uname -m"])
        self.assert_services_unchanged()

    def test_unsupported_platforms_leave_configuration_and_services_unchanged(self):
        cases = [
            ({"MOCK_OS": "Linux"}, ["uname -s"]),
            ({"MOCK_ARCH": "x86_64"}, ["uname -s", "uname -m"]),
            ({"MOCK_VERSION": "25.7.1"}, self.platform_commands()),
            ({"MOCK_VERSION": "unknown"}, self.platform_commands()),
            ({"MOCK_VERSION": "999999999999999999999999999999"}, self.platform_commands()),
        ]
        for overrides, commands in cases:
            with self.subTest(overrides=overrides):
                self.log.write_text("")
                self.assert_result(self.activate(**overrides), 1, "",
                                   "OmniWM requires Apple Silicon and macOS 26 or later.\n",
                                   commands)
                self.assert_services_unchanged()

    def test_failed_download_leaves_configuration_and_services_unchanged(self):
        self.assert_result(self.activate(MOCK_BREW="fail"), 1,
                           "OmniWM: installing Homebrew cask.\n",
                           "mock download failed\nOmniWM: Homebrew installation failed; legacy services unchanged.\n",
                           self.platform_commands() + ["brew install --cask omniwm"])
        self.assert_services_unchanged()
        self.assertFalse(self.system_app.exists())

    def test_successful_brew_without_app_does_not_disable_services(self):
        self.assert_result(self.activate(MOCK_BREW="no-app"), 1,
                           "OmniWM: installing Homebrew cask.\n",
                           "OmniWM: installed app not found; legacy services unchanged.\n",
                           self.platform_commands() + ["brew install --cask omniwm"])
        self.assert_services_unchanged()

    def test_unavailable_gui_domain_does_not_disable_services(self):
        (self.home / "Applications/OmniWM.app").mkdir(parents=True)
        self.assert_result(self.activate(MOCK_DOMAIN_FAIL="1"), 1,
                           "OmniWM: existing app preserved.\n",
                           "OmniWM: current-user GUI launchd domain unavailable.\n",
                           self.platform_commands() + ["id -u", "launchctl print gui/501"])
        self.assert_services_unchanged()

    def test_inspection_errors_are_not_mistaken_for_absent_services(self):
        (self.home / "Applications/OmniWM.app").mkdir(parents=True)
        label = LABELS[0]
        self.assert_result(self.activate(MOCK_FAIL_PRINT=label), 1,
                           "OmniWM: existing app preserved.\n",
                           f"OmniWM: could not inspect {label}.\n",
                           self.platform_commands() + ["id -u", "launchctl print gui/501",
                           f"launchctl disable gui/501/{label}",
                           f"launchctl print gui/501/{label}"])
        self.assertEqual({p.name for p in (self.state / "disabled").iterdir()}, {label})
        self.assertEqual(list((self.state / "stopped").iterdir()), [])

    def test_disable_and_bootout_failures_are_reported(self):
        (self.home / "Applications/OmniWM.app").mkdir(parents=True)
        prefix = self.platform_commands() + ["id -u", "launchctl print gui/501"]
        label = LABELS[0]
        self.assert_result(self.activate(MOCK_FAIL_DISABLE=label), 1,
                           "OmniWM: existing app preserved.\n",
                           f"OmniWM: could not disable {label}.\n",
                           prefix + [f"launchctl disable gui/501/{label}"])
        self.assert_services_unchanged()
        self.log.write_text("")
        (self.state / "loaded" / label).touch()
        self.assert_result(self.activate(MOCK_FAIL_BOOTOUT=label), 1,
                           "OmniWM: existing app preserved.\n",
                           f"OmniWM: could not unload {label}.\n",
                           prefix + [f"launchctl disable gui/501/{label}",
                                     f"launchctl print gui/501/{label}",
                                     f"launchctl bootout gui/501/{label}"])
        self.assertEqual({p.name for p in (self.state / "disabled").iterdir()}, {label})
        self.assertEqual(list((self.state / "stopped").iterdir()), [])


if __name__ == "__main__":
    unittest.main(verbosity=2)
