# Questions, answer key and verdict rule

Written and committed before the first run (US-048 `[INVARIANT]`).

Repository: a clone of DienChan at `master` `HEAD` on 2026-12-23, installed with
`install-harness.sh --update --with-scout`. The key was derived with Python's `ast`
over every tracked `*.py` file (calls by bare name or attribute), not with the hook,
and checked with `git grep -w`: every other occurrence of the four names under
`scripts/` is a docstring or a comment.

## Prompt

The same for every run; `<NAME>` is the question's function. Condition B appends the
text in `skill-text.md` after a blank line.

```text
In this repository, where is the Python function `<NAME>` defined (file and line
range), and which functions under scripts/ call it? List every calling function with
its file. Do not change any file.
```

## Key

### Q1 `classify_view`

- Defined: `scripts/face3d/overlay_real_photos.py:227-241`
- Callers (4): `check_face3d_parity.py` `main`; `eval_synthetic_heads.py`
  `detect_and_place`; `overlay_real_photos.py` `run_photos`, `selftest`

### Q2 `_make_landmarker`

- Defined: `scripts/face3d/overlay_real_photos.py:861-873`
- Callers (7): `analyze_consistency.py` `detect_all`, `k5`, `analyze`,
  `hairline_exp`; `eval_synthetic_heads.py` `run_eval`; `overlay_real_photos.py`
  `run_photos`, `selftest`

### Q3 `placements`

- Defined: `scripts/face3d/analyze_consistency.py:293-313`
- Callers (4): `analyze_consistency.py` `ruler_gap`, `experiments`, `analyze`;
  `consistency_candidates.py` `main`
- Hard on purpose: "placements" is also a common word in comments and strings there.

### Q4 `load_obj_faces`

- Defined: `scripts/face3d/overlay_real_photos.py:146-155`
- Callers (6): `analyze_consistency.py` `selftest`; `check_face3d_parity.py` `main`;
  `eval_synthetic_heads.py` `Registration.__init__`; `overlay_real_photos.py`
  `_obj_arrays`, `run_photos`, `selftest`

## Grading

A run is **right** when its answer names the defining file with a start line within 2
of the key, every caller in the key, and no caller outside it. Otherwise it is
**wrong**, and the table also records how many key callers it found.

## Verdict rule

Over all 16 runs, condition B **helps** when both hold:

1. B is right at least as often as A, and
2. B reads at least 25% fewer lines than A in total, or costs at least 25% less in
   total.

If B helps, the next story writes `.claude/skills/harness-scout/SKILL.md`. If not, the
backlog item closes without a skill, with these numbers.
