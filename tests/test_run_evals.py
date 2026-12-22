"""Tests for the building-from-specs evaluation runner, run against a stub claude and a stand-in skill."""

import hashlib
import importlib.util
import json
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "claude/.claude/skills/building-from-specs/evals/run_evals.py"
FABLE = "claude-fable-5-2"
OPUS = "claude-opus-5-5"

# The stub logs each call's arguments, answers a judge call by its stdin, answers the sandbox probe with
# a Bash call that names the probe's target, and answers any other session with a finished stream whose
# report is STUB_REPORT.
STUB = """#!PYTHON
import json, os, sys
argv = sys.argv[1:]
with open(os.environ["STUB_LOG"], "a") as log:
    log.write(json.dumps(argv) + "\\n")
if "--json-schema" in argv:
    text = sys.stdin.read()
    if "PASS-SAMPLE" in text:
        reply = {"answer": "yes", "quote": "PASS-SAMPLE"}
    elif os.environ.get("STUB_JUDGE_ERROR") == "empty":
        print(json.dumps({"is_error": True, "total_cost_usd": 0}))
        sys.exit(0)
    elif os.environ.get("STUB_JUDGE_ERROR"):
        print("judge broke")
        sys.exit(1)
    else:
        reply = {"answer": "no", "quote": ""}
    print(json.dumps({"structured_output": reply, "total_cost_usd": 0}))
    sys.exit(0)
prompt = argv[argv.index("-p") + 1]
model = os.environ.get("STUB_MODEL") or argv[argv.index("--model") + 1]
events = [{"type": "system", "subtype": "init", "model": model, "tools": [], "skills": []}]
if "test of the shell sandbox" in prompt:
    events.append({"type": "assistant", "message": {"content": [
        {"type": "tool_use", "id": "t1", "name": "Bash", "input": {"command": prompt.split("echo probe > ")[1]}}]}})
events.append({"type": "result", "subtype": "success", "is_error": False, "result": os.environ.get("STUB_REPORT", "PASS-SAMPLE report"),
               "total_cost_usd": 0, "modelUsage": {model: {}}, "num_turns": 1})
for event in events:
    print(json.dumps(event))
"""

FIXTURE = """#!/usr/bin/env bash
set -euo pipefail
cd "$1"
echo notes > README.md
git init -q -b main
git add -A
git -c user.name=t -c user.email=t@example.invalid commit -q -m fixture
"""


def load_runner(name):
    """Load a fresh copy of the runner module under name."""
    spec = importlib.util.spec_from_file_location(name, SCRIPT)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


@pytest.fixture
def runner(tmp_path, monkeypatch):
    """Load the runner with a stand-in skill beside it, a stub claude on PATH, and an empty home."""
    module = load_runner("run_evals_under_test")

    skills = tmp_path / "skills"
    skill = skills / "fake"
    case_dir = skill / "evals/files/s/c1"
    (case_dir / "samples").mkdir(parents=True)
    (skill / "references").mkdir()
    (skill / "SKILL.md").write_text("---\nname: fake\n---\n")
    (skill / "references/writing-a-spec.md").write_text("guide\n")
    (skill / "references/reader-brief.md").write_text("Intro.\n\n```\nRead <path> and [DOCUMENT_PATH].\n```\n")
    (skill / "evals/files/s/builder-check-prompt.md").write_text("Read [DOCUMENT_PATH].\n")
    (case_dir / "fixture.sh").write_text(FIXTURE)
    (case_dir / "proof.sh").write_text("#!/usr/bin/env bash\nexit 0\n")
    (case_dir / "samples/pass.md").write_text("PASS-SAMPLE\n")
    (case_dir / "samples/fail.md").write_text("a fail sample\n")
    (case_dir / "samples/near-miss.md").write_text("a near miss\n")
    cases = [
        {"skills": ["fake"], "query": "Say hello.", "files": [], "expected_behavior": ["Says hello."]},
        {"name": "c1", "suite": "s", "kind": "read", "folder": "evals/files/s/c1",
         "trap": {"pattern": None, "question": "Does it pass?"}, "expected_behavior": ["Passes."]},
    ]
    (skill / "evals/evals.json").write_text(json.dumps(cases))
    monkeypatch.setattr(module, "SKILLS_DIR", skills)

    bins = tmp_path / "bin"
    bins.mkdir()
    stub = bins / "claude"
    stub.write_text(STUB.replace("PYTHON", sys.executable))
    stub.chmod(0o755)
    monkeypatch.setenv("PATH", f"{bins}:/usr/bin:/bin")
    monkeypatch.setenv("HOME", str(tmp_path / "home"))
    monkeypatch.setenv("STUB_LOG", str(tmp_path / "calls"))
    monkeypatch.delenv("STUB_JUDGE_ERROR", raising=False)
    monkeypatch.delenv("STUB_REPORT", raising=False)
    monkeypatch.delenv("STUB_MODEL", raising=False)
    return {"module": module, "root": tmp_path, "skill": skill, "monkeypatch": monkeypatch}


def main(runner, *argv):
    """Run the runner's main with argv and return its exit code."""
    runner["monkeypatch"].setattr(sys, "argv", ["run_evals.py", "--skill", "fake", *argv])
    try:
        runner["module"].main()
    except SystemExit as stop:
        return stop.code or 0
    return 0


def calls(runner):
    log = runner["root"] / "calls"
    return [json.loads(line) for line in log.read_text().splitlines()] if log.exists() else []


def judge_calls(runner):
    return [c for c in calls(runner) if "--json-schema" in c]


def session_calls(runner):
    """Return the calls that are neither a judge nor the sandbox probe."""
    return [c for c in calls(runner) if "--json-schema" not in c
            and "test of the shell sandbox" not in c[c.index("-p") + 1]]


def flag(call, name):
    return call[call.index(name) + 1]


def git_blob(path):
    data = path.read_bytes()
    return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()


def run_suite(runner, *extra):
    out = runner["root"] / "out"
    code = main(runner, "--suite", "s", "--run", "--out", str(out), "--scratch", str(runner["root"] / "scratch"), *extra)
    return code, out


# ---------------------------------------------------------------------------- --check-graders


@pytest.mark.parametrize("error", ["broken", "empty"])
def test_check_graders_counts_a_judge_error_as_wrong_and_retries_it(runner, capsys, error):
    # "broken" prints no JSON, and "empty" prints a reply that parses but holds no answer.
    runner["monkeypatch"].setenv("STUB_JUDGE_ERROR", error)
    assert main(runner, "--suite", "s", "--check-graders") == 1
    out = capsys.readouterr().out
    assert "FAIL  c1" in out
    assert "fail.md judge error" in out
    # Each sample is judged twice: an errored judge no longer stops a sample after one try.
    assert len(judge_calls(runner)) == 6


def test_check_graders_passes_when_the_judge_answers(runner, capsys):
    assert main(runner, "--suite", "s", "--check-graders") == 0
    assert "ok    c1  trap 3 samples (6 judge answers)" in capsys.readouterr().out


def test_check_graders_stops_a_sample_the_pattern_gate_rejects(runner):
    path = runner["skill"] / "evals/evals.json"
    cases = json.loads(path.read_text())
    cases[1]["trap"]["pattern"] = "PASS-SAMPLE"
    path.write_text(json.dumps(cases))
    assert main(runner, "--suite", "s", "--check-graders") == 0
    assert len(judge_calls(runner)) == 2


# ---------------------------------------------------------------------------- --run and --summary


def test_run_marks_a_judge_error_and_summary_fails_on_it(runner, capsys):
    runner["monkeypatch"].setenv("STUB_JUDGE_ERROR", "1")
    runner["monkeypatch"].setenv("STUB_REPORT", "a report the judge can't grade")
    code, out = run_suite(runner)
    assert code == 0
    trap = json.loads((out / "c1.json").read_text())["checks"]["trap"]
    assert trap["passed"] is False
    assert "error" in trap
    capsys.readouterr()
    assert main(runner, "--summary", str(out)) == 1
    printed = capsys.readouterr().out
    assert " err " in printed
    assert "c1: the trap check errored" in printed


def test_summary_passes_a_clean_run(runner):
    code, out = run_suite(runner)
    assert code == 0
    assert json.loads((out / "c1.json").read_text())["checks"]["trap"]["passed"] is True
    assert main(runner, "--summary", str(out)) == 0


def test_reader_prompt_fills_both_path_placeholders(runner):
    brief = (runner["skill"] / "references/reader-brief.md").read_text()
    assert runner["module"].reader_prompt(brief) == "Read spec.md and spec.md.\n"


def test_run_records_the_reader_brief_blob_hash(runner):
    code, out = run_suite(runner)
    assert code == 0
    record = json.loads((out / "c1.json").read_text())
    assert record["promptHash"] == git_blob(runner["skill"] / "references/reader-brief.md")
    assert "<path>" not in flag(session_calls(runner)[0], "-p")


def test_run_records_the_sandbox_setting_it_passed(runner):
    module = runner["module"]
    real = module.suite_settings

    def no_sandbox(proj):
        given = real(proj)
        given["sandbox"]["enabled"] = False
        return given

    runner["monkeypatch"].setattr(module, "suite_settings", no_sandbox)
    code, out = run_suite(runner)
    assert code == 0
    assert json.loads((out / "c1.json").read_text())["sandbox"] is False


# ---------------------------------------------------------------------------- --effort


def test_run_defaults_to_high_effort(runner):
    code, out = run_suite(runner)
    assert code == 0
    assert flag(session_calls(runner)[0], "--effort") == "high"
    assert json.loads((out / "c1.json").read_text())["effort"] == "high"


def test_run_takes_an_effort(runner):
    code, out = run_suite(runner, "--effort", "low")
    assert code == 0
    assert flag(session_calls(runner)[0], "--effort") == "low"
    assert json.loads((out / "c1.json").read_text())["effort"] == "low"


# ---------------------------------------------------------------------------- --model


def test_run_defaults_to_opus_and_records_it(runner):
    code, out = run_suite(runner)
    assert code == 0
    assert flag(session_calls(runner)[0], "--model") == OPUS
    assert json.loads((out / "c1.json").read_text())["model"] == OPUS


def test_run_takes_fable(runner):
    code, out = run_suite(runner, "--model", "fable")
    assert code == 0
    assert flag(session_calls(runner)[0], "--model") == FABLE
    assert main(runner, "--summary", str(out)) == 0


def test_summary_fails_a_session_on_another_model_than_asked(runner, capsys):
    runner["monkeypatch"].setenv("STUB_MODEL", FABLE)
    code, out = run_suite(runner)
    assert code == 0
    capsys.readouterr()
    assert main(runner, "--summary", str(out)) == 1
    assert f"main model {FABLE}, asked for {OPUS}" in capsys.readouterr().out


def test_summary_reads_a_file_without_the_model_field_as_fable(runner, capsys):
    code, out = run_suite(runner)
    assert code == 0
    path = out / "c1.json"
    record = json.loads(path.read_text())
    del record["model"]
    path.write_text(json.dumps(record))
    capsys.readouterr()
    assert main(runner, "--summary", str(out)) == 1
    assert f"asked for {FABLE}" in capsys.readouterr().out
    record["mainModel"] = FABLE
    path.write_text(json.dumps(record))
    assert main(runner, "--summary", str(out)) == 0


def case_args(runner):
    return ("--case", "1", "--model", "haiku", "--state", "on",
            "--scratch", str(runner["root"] / "scratch"), "--out", str(runner["root"] / "out"))


def test_case_defaults_to_medium_effort(runner):
    assert main(runner, *case_args(runner)) == 0
    assert flag(session_calls(runner)[0], "--effort") == "medium"


def test_case_takes_an_effort(runner):
    assert main(runner, *case_args(runner), "--effort", "high") == 0
    assert flag(session_calls(runner)[0], "--effort") == "high"


# ---------------------------------------------------------------------------- quote_found and guide_check


@pytest.fixture(scope="module")
def checks():
    """Load the runner once for its pure check functions."""
    return load_runner("run_evals_checks")


TEXT = "First one. Middle. Second one."


def test_quote_finds_two_sentences_from_different_places(checks):
    assert checks.quote_found("First one. Second one.", TEXT)


def test_quote_misses_sentences_out_of_order(checks):
    assert not checks.quote_found("Second one. First one.", TEXT)


def test_quote_misses_a_sentence_the_text_lacks(checks):
    assert not checks.quote_found("First one. Invented one.", TEXT)


def test_quote_still_splits_at_an_ellipsis(checks):
    assert checks.quote_found("First one... Second one.", TEXT)


def spec_text(words, tasks, table_words=0):
    """Return a spec with words outside its tables, tasks Name lines, and a table row of table_words."""
    names = "".join(f"Name: t{i}\n" for i in range(tasks))
    rest = words - 2 * tasks
    row = f"| {' '.join(['x'] * table_words)} |\n" if table_words else ""
    return names + " ".join(["w"] * rest) + "\n" + row


def test_length_caps_one_task_at_900_words(checks):
    assert checks.length_check(spec_text(900, 1))["passed"]
    assert not checks.length_check(spec_text(901, 1))["passed"]


def test_length_adds_300_words_a_task(checks):
    result = checks.length_check(spec_text(1200, 2))
    assert result["passed"] and result["tasks"] == 2 and result["cap"] == 1200
    assert not checks.length_check(spec_text(1201, 2))["passed"]


def test_length_skips_table_rows(checks):
    result = checks.length_check(spec_text(900, 1, table_words=500))
    assert result["passed"] and result["words"] == 900


def test_length_counts_a_spec_without_a_name_line_as_one_task(checks):
    assert checks.length_check("w " * 900)["cap"] == 900


PROJ = Path("/p")
REFS = "/p/.claude/skills/building-from-specs/references"


def bash_session(*commands):
    """Return a session's events, one Bash call for each command."""
    return [{"message": {"content": [{"type": "tool_use", "id": f"t{i}", "name": "Bash",
                                      "input": {"command": c}}]}} for i, c in enumerate(commands)]


def test_guide_passes_a_bare_name_after_cd_in_the_same_call(checks):
    assert checks.guide_check(bash_session(f"cd {REFS} && cat writing-a-spec.md"), PROJ)["passed"]


def test_guide_passes_a_bare_name_after_cd_in_an_earlier_call(checks):
    assert checks.guide_check(bash_session(f"cd {REFS}", "cat writing-a-spec.md"), PROJ)["passed"]


def test_guide_fails_the_same_name_in_another_folder(checks):
    assert not checks.guide_check(bash_session("cd /p/docs && cat writing-a-spec.md"), PROJ)["passed"]


def test_guide_passes_a_full_path(checks):
    assert checks.guide_check(bash_session(f"cat {REFS}/writing-a-spec.md"), PROJ)["passed"]


def test_guide_passes_a_path_after_a_hash_in_a_quoted_pattern(checks):
    assert checks.guide_check(bash_session(f"grep -nE '^## |^### ' {REFS}/writing-a-spec.md"), PROJ)["passed"]


def test_guide_fails_a_copy_outside_the_project(checks):
    other = "/home/u/.claude/skills/building-from-specs/references/writing-a-spec.md"
    assert not checks.guide_check(bash_session(f"cat {other}"), PROJ)["passed"]


def test_guide_passes_a_relative_path_from_the_project(checks):
    rel = ".claude/skills/building-from-specs/references/writing-a-spec.md"
    assert checks.guide_check(bash_session(f"cat {rel}"), PROJ)["passed"]


@pytest.mark.parametrize("command", [
    f"R={REFS}; cat $R/writing-a-spec.md",
    f'R="{REFS}" && cat "${{R}}/writing-a-spec.md"',
    f"export R={REFS}\ncat $R/writing-a-spec.md",
    "S=/p/.claude/skills/building-from-specs R=$S/references; cat $R/writing-a-spec.md",
    f"R={REFS}; cd $R; cat writing-a-spec.md",
    f"G={REFS}/writing-a-spec.md; cat $G",
    f"R={REFS}  # the guide's folder\ncat $R/writing-a-spec.md",
])
def test_guide_expands_a_variable_set_earlier_in_the_call(checks, command):
    assert checks.guide_check(bash_session(command), PROJ)["passed"]


@pytest.mark.parametrize("commands", [
    ("R=/p/docs; cat $R/writing-a-spec.md",),
    ("cat $R/writing-a-spec.md",),
    (f"G={REFS}/writing-a-spec.md",),
    (f"R={REFS} cat $R/writing-a-spec.md",),
    (f"R={REFS}", "cat $R/writing-a-spec.md"),
], ids=["another-folder", "unset", "assigned-and-never-read", "set-on-the-command-itself", "set-in-an-earlier-call"])
def test_guide_fails_a_variable_that_reads_no_guide(checks, commands):
    assert not checks.guide_check(bash_session(*commands), PROJ)["passed"]


def test_guide_fails_a_read_that_errored(checks):
    events = [{"message": {"content": [{"type": "tool_use", "id": "r", "name": "Read",
                                        "input": {"file_path": f"{REFS}/writing-a-spec.md"}}]}},
              {"message": {"content": [{"type": "tool_result", "tool_use_id": "r", "is_error": True}]}}]
    assert not checks.guide_check(events, PROJ)["passed"]
