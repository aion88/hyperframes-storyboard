# hyperframes-storyboard: install playbook for a Claude Code agent

You were given this repository to set hyperframes-storyboard up for a human on their machine. Do the parts an
agent can do, then guide the human through the parts only they can do, one step at a time,
verifying each step before the next. Tell them what you are about to run before you run it.

## Hard rules

- Never ask the human to paste a secret (token, API key) into the chat. Never print one. Do not
  run `env`, `printenv`, `security ... -w`, or read the config file that holds a token.
- Do not touch the system keychain yourself. If a system dialog appears, stop and tell the human
  what it is for; do not click through it for them.
- Do not drive the human's real browser profile with another binary (no Playwright or Puppeteer
  on their profile). The human opens the page in their own browser.
- Do not create a GitHub repo, push, or send anything anywhere. Everything here is local.
- Ask before installing software (package managers, casks, packages outside a private venv).
- Do not modify files outside this repo and the composition folder the human names.

## Part A: what you do

1. **Check the machine.** macOS (scripts are zsh), `python3 --version` 3.9 or newer. Stop and say so if the machine is not supported.
2. **Ask the human the questions you need**, then proceed: the path of the HyperFrames composition folder (it contains `index.html`) they want to storyboard. Nothing leaves their machine for this answer.
3. **Run the installer** from the repo root: `./install.sh`. It only checks, it installs nothing. Read its
   output; it lists what is missing.
4. **Prerequisites.** ffmpeg and ffprobe, Node with `npx`, Claude Code signed in (`claude` answers). Offer to install what is missing, ask first, report the rest.
5. **Verify.** Run `tests/test-storyboard.sh` and read the result line by line. Fix what is fixable.

## Part B: what only the human can do

Walk through these one at a time. After each, verify it yourself when a command can, otherwise
ask the human to confirm what they see.

1. Sign in to Claude Code with their own account if `claude` is not signed in.
2. Start the canvas: `./storyboard <composition-folder>`, then open http://127.0.0.1:8798/ in their own browser.
3. Click a keyframe, move one element, and confirm the move shows up after leaving the live frame (Escape).

## Done means

`./install.sh` prints no `MANQUE`, the test suite ends with `TEST STORYBOARD : OK`, and the human sees their plans as rows of 3 keyframes. Report what works, what you could not verify, and what the human still has to
do. Do not claim success on a step you did not check.

## If something fails

Quote the exact error, name the tool, say what is needed to fix it, and ask. Do not work around a
failure by changing the design or skipping a check.
