# Open decisions round

Step 4 of `harness-intake` runs this before it proposes a new packet or fills in
a draft one.

## Story ID in PR mode

In PR mode (`.harness/git-mode` holds `pr`), a new packet's ID is the story's
key in the team's tracker (`PROJ-123`), or the one the human gives; never
propose the next local number. When the request names no key, the ID is an
open decision for the round below.

## The round

1. List the decisions the packet needs that the request and the docs leave open:
   scope, behavior, proof, the files it may touch.
2. Look up facts (what a file says, what the code does, what past stories did)
   yourself. Do not ask the human for them.
3. Ask the human the open decisions whose prerequisites are settled, all in one
   numbered round, each with your recommended answer and a one-line reason.
4. Apply the answers and repeat for the decisions they unblock until none is open.

Skip the round when nothing is open. The questions add no lane, gate or risk
rule; if an answer changes the scope, run Step 3 again on the new scope.
