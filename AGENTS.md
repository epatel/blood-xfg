This is a Blood package (`package.blood` + `.blood` files).
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run `blood check` and `blood test` after edits (both auto-sync disk).
`src` is the library and the `xfg` command; `web` is the browser editor, a second package that uses it.
Before a commit, run `make check`: check, lint, tests, the scripts in `self` and `examples`, and the commands in the documentation.
A new command, tag or rule goes in `src/card.blood`, `docs/reference.md` and `docs/index.html`. After a change of how the editor looks, run `sh docs/pictures.sh`.
Don't run several `blood build` of this folder at the same time; they stop each other.

## Code health

- Before a commit, run `aihealth delta`, and fix what it says is new or worse in the code you changed, or say why it has
  to be so. Hooks in `.claude/settings.json` tell the same after each edit. `aihealth scan .` gives an overview.
- It needs [aihealth](https://github.com/epatel/ai-health) 0.9.0 (`uv tool install "git+https://github.com/epatel/ai-health@v0.9.0"`)
  and a Blood grammar in `~/blood-grammar`, made by `scripts/build_blood_grammar.py` in its repo. In a shell, set
  `PYTHONPATH=~/blood-grammar`. Without the grammar the `.blood` files are left out without a word, so a scan that
  names none of them says nothing about this code.

## Project stage: Building, before 1.0 (since 2026-12-28)

- Focus: get the core working from end to end, and learn from it. Prefer simple code that is easy to change.
- Every database has a migration path, also at this stage. This is the user's decision and goes before what
  `cards/project-lifecycle.md` says about Building. A schema change is a new step in `src/migrate.blood`, with
  a test database of the version before it. Never edit a step that is committed.
- Development data is disposable, but say what you wipe before you do it. Keep this data anyway: nothing.
- Break commands, template tags and other formats freely. Update all callers in the same change. Keep no
  compatibility code, except the migrations.
- Test the core logic.
- Not now: backups, monitoring, scaling.
- Only the user changes the stage. Propose Running before real users or data that cannot be recreated arrive.
- Read `cards/project-lifecycle.md` only to change the stage.

## Cards

@CARDS.md
