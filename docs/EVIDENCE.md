# Evidence

What counts as proof for each kind of change: use it to plan a story's Validation
and to check a finished story. It names no tools; use what the repository has.
The harness owns this file and `--update` replaces it, so keep rules for one
project in `docs/product/`.

Pick the kind by what the change touches and by the form in which people receive
it. A change can have several: web code that ships inside a phone app is both UI
and device build. Prove what the story claims and what it could break, not every
item in a row.

## Rules for every kind

1. **Independent.** The check shares no table, script, intermediate result or
   expected value with the method that made the result. If both can be wrong in
   the same way, it proves nothing. A faked response comes from a recorded real
   one, the dependency's documentation or types, or a contract test. List every
   edit made to a recorded one next to it.
2. **Shown to fail.** A check that will run again has been seen to fail: break
   the behavior once, or cite a real failure it caught. This does not apply to a
   one-time comparison or to a person's judgment.
3. **Kept.** Proof that should keep holding runs in a rung (`.harness/<rung>`).
   Without such a rung, or when it needs a device or a person, record the steps to
   repeat it.
4. **Honest about its limits.** Evidence says what it does not cover: systems,
   cases and records not checked.
5. **One miss counts for all.** An error found in a sample puts in doubt
   everything made the same way. Fixing only the sampled items does not close it.
6. **Newer than the change.** Proof made before the last change to what it proves
   no longer counts.

## Proof by kind

| Kind | Proof | Looks like proof, but is not | Produced by |
| --- | --- | --- | --- |
| UI | The changed behavior, driven in the running app the way a user reaches it, with the resulting state read back. For looks, a picture compared with the expected look | A screenshot nobody compared; a page that loads without errors; tests of the logic behind the screen | A script in a rung; an agent or a human for looks |
| Mobile or device build | The package people will get, installed on a device: its version or hash read back there, and the change driven there. For an update, stored data equal before and after, read after a restart | The same code in a desktop browser; a build that succeeds; an emulator, when the claim is about real hardware | A rung for the package contents; an agent or a human on a named device |
| Data or generated content | A comparison with the source by a second method. Counts of expected, missing and duplicate items. For a sample, its size and who chose it. For a migration of data users already have, the stored data before and after, and the way back | A check that reads the producer's own tables; valid format; differences explained but not resolved; the producer reading its own output again | A script in a rung for counts and format; a fresh agent or a human with the source for content |
| Pipeline or compiler | Known inputs with expected outputs taken from the spec or worked out by hand; the output used by its real consumer; bad input rejected | Exit code 0; expected output copied from the current output; one good stage in the middle | Tests in a rung |
| Service or API | Requests to a running instance, reading both the response and the stored effect. Refused requests and a failing dependency too | Tests with every dependency faked; a status code alone | Tests in a rung against a real store; a check of the deployed version |
| Command-line tool or script | Runs on each supported system from a clean environment: exit code, output, and files changed, including outside the target folder. Cases it must refuse | A pass on the author's machine, with its settings and identity; its own success message; a faked file system for a command that deletes | Tests in a rung on each system; a reviewer with real files for anything that deletes or overwrites |
| Docs or skills for agents | A cold start (below), for a change in what the document tells an agent to do | The author reading it again; a link check; a run by an agent that knows the story | A fresh agent |

For a kind not listed, apply the rules and write its proof in the story.

## Cold start

A fresh agent gets a throwaway checkout and the path of the document, and nothing
about the story. It does what the document is for and reports what worked, what
failed and where it had to guess. A driver (a script that starts and
operates the app), a setup script or a feature map needs one when it is new, or
when its steps or what they need change. A typo or a new link does not.
