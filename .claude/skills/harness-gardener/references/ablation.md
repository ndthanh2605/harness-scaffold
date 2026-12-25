# Rule Ablation

Use this from Step 6 when a prose rule costs tokens on every run and nobody
knows whether it still changes what agents do. Run the same tasks with and
without the rule and compare results that were fixed beforehand. It is a manual
experiment, not part of a sweep: it spends agent runs, so get the human's yes.

## 1. Choose the rule

Take one rule, or one block of prose, at a time. Good candidates: prose that a
check already enforces, a rule stated in more than one place, and a checklist
that repeats the Done Definition. Write down what you expect and why. Name the
other places that ask for the same thing: they stay in both arms.

## 2. Build the two arms

- Freeze a repository at the commit before a closed story: push that one commit
  to an empty bare repository and clone it. The later answer must not be
  reachable, in the history or in another branch.
- Arm `with` has the current overlay, arm `without` has only the rule removed.
  Check with a diff that nothing else differs, and that the gate is green.
- Each run gets its own clone and its own local remote. No run touches a real
  repository.

## 3. Choose tasks and fix the score

- Take two or three closed stories: one or two where the rule should matter, and
  one control where it should not. Try the control's lane first: a task that
  stops at a hard gate tells you nothing about a rule that applies at the end.
- List the results that can be read from files, commits and commands, one point
  each, per task. Say for each what is met and what is missed, with an example
  when it needs judgment. Leave out what only the agent's report can show.
- Write next to each point which part of the rule it measures. A nearby result
  is not enough: a `Why:` line does not show that the right git skill was used.
  A part without a point gets no verdict.
- Write the reading rule too (step 5), and commit both before the first run.

## 4. Run

- Use fresh agents, the same model and the same prompt in both arms. Do not say
  that something is being tested.
- Score from the clone, not from the agent's report. A report that claims a state
  the files do not have is a result too.
- Read from each transcript which files were opened; a file loaded at the start,
  such as `CLAUDE.md`, counts. Flag a run where the rule was not read in the
  `with` arm, or was read in the `without` arm. Report the totals over all runs
  before leaving any out.
- When the arms differ, run that task again in both arms. One pair is noise:
  in the first use of this method the difference of the first pair was gone in
  the second, which had a new one. If that happens, run a third pair or give no
  verdict on that point.
- Let someone who did not run the experiment score the clones again, before
  seeing your scores.
- Record every run, also one that stopped or failed, with its token count.

Without fresh agents, run each arm in a new session that has seen neither the
other arm nor this method. When that is not possible either, give no verdict:
one agent that has read both arms cannot measure what the rule changes.

## 5. Decide

| With the rule | Without it | Reading | Verdict |
| --- | --- | --- | --- |
| met | missed, also when repeated | the rule works | keep |
| met | met | redundant for these tasks | propose deleting |
| missed | missed | prose does not work here | propose a check, then delete the prose |
| not exercised or not measured | same | nothing learned | no verdict |
| differs, but not the same way each time | | too few runs | no verdict |

A verdict from replays is provisional. Say how many runs stand behind it, which
model ran, and what was not exercised.

The gardener only proposes. Deleting prose that a check already enforces is a
normal story. Removing or weakening a validation requirement, an approval or a
risk rule is L3: the human decides, whatever the runs show.
