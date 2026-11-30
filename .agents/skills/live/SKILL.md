---
name: live
description: >-
  Start the live voice talker from the session you're in. live-talker v2
  (`python3 -m livetalker`, gpt-audio-mini via the AI Service Router) holds the
  voice in consult mode with the voice check on, and this session becomes the
  thinker. The talker sends each of Francis's turns here as a request; this
  session answers with the tell_talker tool, and continues on screen after
  hand_back. Use it when Francis
  types /live, or says "go live", "start the live talker" or "live voice". Don't
  use it for "let's talk", "start voice" or "talk to me": those go to /talk,
  which stays the fallback. Optional arguments are `pane` (run the talker in a
  Herdr pane so he can watch the transcript live), `dutch`, and a topic for the
  session brief.
---

# live: Mini talks, this session thinks

The talker is live-talker v2, the `livetalker` package in `~/Code/live-talker` ("Mini", gpt-audio-mini), started in consult mode with the voice check on (Francis, 2026-11-22). It holds the voice and sends each of Francis's turns to you, through the `live-talker` extension socket in Copilot CLI, through the `tell_talker` channel when this session was started with `claude-live`, otherwise through your own inbox socket. You answer through the `tell_talker` MCP tool. The design is in GitHub FrancisBehnen/a-genai-i #85 (map #68). Background is in `~/Code/live-talker/README.md`.

v1 stays available as the fallback: `python3 -u "$HOME/Code/live-talker/talk.py"` with the same route flags. To switch back within v2, use `--mode hybrid` (Mini answers and calls ask_main) or drop `--own-voice`.

## Check first (stop and tell Francis if one fails)
1. **The tool is loaded:** confirm `tell_talker` is connected with `/mcp get tell_talker`.
   - It is registered for Copilot CLI in `~/.copilot/mcp-config.json` and for Claude Code in `~/.claude.json`.
   - If it is not connected, reload MCP servers with `/mcp reload`. Without it, no request can be answered.
2. **Pick the route** (a-genai-i #87). Copilot CLI uses its `live-talker` extension; Claude Code uses the `tell_talker` channel when available, otherwise the inbox socket:
   ```
   if [ -n "${COPILOT_AGENT_SESSION_ID:-}" ]; then echo "ROUTE --copilot-session $COPILOT_AGENT_SESSION_ID"; elif [ -n "${CLAUDE_CODE_MESSAGING_SOCKET:-}" ]; then CH="$HOME/.local/state/live-talker/thinker-$(basename "$CLAUDE_CODE_MESSAGING_SOCKET" .sock).sock"; if test -S "$CH"; then echo "ROUTE --channel-socket $CH"; elif test -S "$CLAUDE_CODE_MESSAGING_SOCKET"; then echo "ROUTE --target-socket $CLAUDE_CODE_MESSAGING_SOCKET"; else echo "NO ROUTE"; fi; else echo "NO ROUTE"; fi
   ```
   - **`--copilot-session`:** the experimental `live-talker` extension listens on a private local socket for this session. If its socket is unavailable, stop and tell Francis to reload extensions or start a new Copilot session.
   - **`--channel-socket`:** this session was started with `claude-live` (`claude --dangerously-load-development-channels server:tell_talker`). Messages arrive as `<channel source="tell_talker" kind=... turn=...>`, wrapping the same labels. Known gap (2026-10-12): a request that arrives during one of your tool calls is attached to that tool result, and the agent may decline one there as untrusted. If you leave one unanswered, say so on screen.
   - **`--target-socket`:** a plain `claude` session. Tell Francis once that messages go through the inbox socket, because the session was not started with `claude-live`. Messages arrive as "Another Claude session sent a message", with the same labels.
   - **`NO ROUTE`:** stop and tell him.
3. **One voice at a time:**
   - No `/talk` talker may be running in this session.
   - `~/.local/bin/voicemode conch status` must say the conch is free. Don't release it yourself. The talker does not take the conch, so this check is the guard.
   - If another live talker is running anywhere, the talker itself refuses with `ERROR: ... another talker is listening`.
4. **Find the mic:** the AirPods index if they are connected, otherwise 0, the built-in mic. Tell Francis which one you picked.
   `ffmpeg -hide_banner -f avfoundation -list_devices true -i "" 2>&1 | sed -n '/audio devices/,$p' | grep -i airpods | sed -E 's/.*\[([0-9]+)\] .*/\1/' | head -n 1`

## Start
1. **Turn the soundfonts off** (VoiceMode's tool-call sounds), so no sound plays over the talker. Run `bash ~/.agents/skills/live/scripts/soundfonts.sh off`. It sets `VOICEMODE_SOUNDFONTS_ENABLED=false` in `~/.voicemode/voicemode.env` and remembers the old value. If the value was already false, it changes nothing.
2. **Arguments:**
   - **A topic:** write the brief with the Write tool to `~/.local/state/live-talker/live-brief.txt`, then add `--system "$(cat ~/.local/state/live-talker/live-brief.txt)"`. Never splice his words into the command line.
   - **`dutch`:** add `--dutch --stt-lang nl`.
3. **Background mode (the default).** Put in MIC as a literal number, and ROUTE as the flag and path from "Pick the route", spelled out literally.
   - In Copilot CLI, use the Bash tool with `mode: "async", detach: true`, not an attached background job: an attached job keeps the session busy and can hold queued messages until the talker exits. Keep the returned shell ID for `read_bash` and `stop_bash`. Detaching requires permission to run outside the sandbox; if unavailable, follow the tool's fallback and explain the limitation. The job outlives Copilot, so stop or hand back before exiting the CLI.
     ```
     umask 077
     LOG="$HOME/.copilot/session-state/$COPILOT_AGENT_SESSION_ID/files/live-talker-$(date +%Y%m%d-%H%M%S)-$$.log"
     printf 'TALK_LOG=%s\n' "$LOG"
     trap 'bash "$HOME/.agents/skills/live/scripts/soundfonts.sh" restore' EXIT
     PYTHONPATH="$HOME/Code/live-talker" python3 -u -m livetalker --model gpt-audio-mini --mic-device MIC ROUTE --mode consult --own-voice < /dev/null > "$LOG" 2>&1
     status=$?
     printf 'TALK_EXIT=%s\n' "$status" >> "$LOG"
     exit "$status"
     ```
     The trap restores soundfonts even if the exit notification is missed. If the job cannot start, restore them yourself. Use the printed `TALK_LOG` as `<output-file>`.
   - In Claude Code, use Bash with `run_in_background: true` and the sandbox off, because it needs the mic, the router and `~/.local/state`:
     ```
     PYTHONPATH="$HOME/Code/live-talker" python3 -u -m livetalker --model gpt-audio-mini --mic-device MIC ROUTE --mode consult --own-voice < /dev/null 2>&1; echo "TALK_EXIT=$?"
     ```
   Wait for the start with `for i in $(seq 40); do grep -qE '^(bridge:|ERROR)' <output-file> && break; sleep 0.5; done; grep -E '^(TALKER|bridge:|ERROR)' <output-file>`. You should see two lines:
   - `TALKER pid=<pid>`: note the pid.
   - `bridge: tools hand_back -> <socket>` (`-> channel <socket>` on the channel route; consult mode gives Mini only hand_back)

   If you see `ERROR:` instead, go to "When it ends". Then check two start-up lines with `grep -E '^(own voice:|barge-in:)' <output-file>`:
   - `own voice: on (TitaNet-S …`: the voice check is on. `own voice: off (…)` means the install at `~/.local/state/live-talker/voice/` is missing or incomplete; tell Francis, the talker runs without it.
   - `barge-in: …` contains `or 6 dB above a steady background` and `(kept loaded: whisper-server)` when barge-in is on (the AirPods). On the built-in mic barge-in is off and these parts are absent.
4. **Pane mode (on request).** Load the `herdr` skill and follow it to split a sibling pane with `--no-focus`.
   - **Run the command.** Use the command above without `< /dev/null`, so Enter can end his turn. The pane's shell does not have this session's variables, so ROUTE goes in with its path spelled out, and `\$?` reaches the pane unexpanded. Add `--dutch --stt-lang nl` as plain words. Add a topic as `--system \"\$(cat ~/.local/state/live-talker/live-brief.txt)\"`, so the pane's shell reads the file. Never expand the brief into the command line.
     ```
     herdr pane run <pane> "PYTHONPATH=\"\$HOME/Code/live-talker\" python3 -u -m livetalker --model gpt-audio-mini --mic-device MIC ROUTE --mode consult --own-voice; echo TALK_EXIT=\$?"
     ```
   - **Watch it:** run `herdr pane wait-output <pane> --regex 'TALK_EXIT=[0-9]+' --source recent-unwrapped` with `run_in_background: true` in Claude Code, or `mode: "async", detach: true` in Copilot CLI. Never run it in the foreground, because that blocks every request.
   - **Get the pid:** `herdr pane read <pane> --source recent-unwrapped --lines 20` shows the `TALKER pid=` line.
5. **Tell Francis on screen,** in a line or two:
   - He is live and speaks after the bell.
   - The mic you picked.
   - "Say 'hand back' when you're done, or type stop."
   Then **end your turn.** The talker's messages reach you while you are idle or between tool calls.

## While it runs
You read along with the transcript of Francis's conversation with Mini, and you correct Mini only when it is going in a wrong direction. Each message from the talker is a label plus its content, nothing else. In the content, `Francis (whisper):` is his own words as the local whisper transcript has them, and `Mini:` is what Mini said aloud. Whisper can mishear words, especially names.
- **Transcripts** come in as `[live transcript, turn N]`, after every turn. In consult mode Mini's words there are only its acknowledgement; the answer is yours.
  - They are read only. Stay silent unless a turn makes you act or park something, and keep anything on screen to a few words, because it is not heard.
  - Make one short `tell_talker` correction, one or two spoken sentences, only if Mini got something wrong: it misunderstood him, reworded a name, path or number into something different, or told him something wrong.
  - Mini heard his audio, so a word that only whisper gets wrong is not Mini's mistake.
  - **Say what you do.** Francis may be away from the screen. When a turn makes you act (hand out work, change a file, add or move a card) or park something for later, tell him in one short spoken sentence through `tell_talker`: what you did or what you parked, nothing more. A note on screen alone does not reach him. A turn you only read needs no message.
  - Each message you send unprompted waits in the talker's relay queue (#91). The talker reads it word for word in Mini's voice, through a request with no conversation in it, once Mini's reply has played: at the turn boundary, or while Francis is quiet at the mic. A reply that holds the queue (Mini called hold_messages, or its last words end in "?") keeps it waiting until his next turn has been answered by a reply that does not hold. A chain of question-ending replies keeps it waiting with no cap (#96), so replace or retract a message that goes stale. It is read at once when he asks for his messages, and never between his turn and Mini's reply to it. Two or more waiting messages are read as one: "Two messages from the main agent arrived while we were talking. Message 1: ... Message 2: ...". The next transcript shows it as `Opus (unprompted|late answer|2 messages, merged): "..."` plus `Mini relayed (word for word|reworded): "..."`. `reworded` is a hint, not a verdict (it counts "3" against "three"): correct again only if the meaning changed.
  - When Francis cuts Mini off, the next transcript carries `Unheard: "…"`, the rest of Mini's reply he did not hear; Mini does not know it and never repeats it. Usually let it go: he barged in because he already had the point. Resurface it, as a short queued message in your own words, only when it held something he still needs (an answer, a number, a decision), and at a fitting moment, typically once the topic he cut in with is closed. If he asks "what were you going to say?", answer from it.
  - Barge-in is on only on a headset that plays the output (the AirPods); on the built-in mic it is off by design.
  - A transcript that ends with `Stopped: ...` is the last one: the session was stopped mid-turn (by you or by Ctrl-C), and Mini's words in it may be cut short.
- **Requests** come in as `[live request from Francis, turn N: answer via tell_talker]`, one for each of his turns (consult mode). `Francis (whisper):` carries his words. Mini only acknowledges, in a few words, and never gives the answer: you do.
  - Answer only with `mcp__tell_talker__tell_talker` (param `text`): one to three short spoken sentences, plain text with no markdown, code or file paths. The talker reads your answer to him word for word, so write it as he should hear it. Your on-screen text is not heard.
  - For a greeting, thanks or a plain remark, send nothing.
  - When you answer a live request, pass its Request id as tell_talker's `answers` (the request says `Request id: q7. Answer with tell_talker answers="q7".`). The talker then never reads an answer to a request he replaced.
  - `replaces=<id>` or `retract=<id>` changes or drops a message of yours that is still queued. A message that is being read cannot be replaced; send a correcting one.
  - Lines a request may carry:
    - `Cut:` he spoke over a reading. It names the part he heard last and the parts he did not hear; those are not read again. Resend only what he still needs.
    - `Replaces:` he went on after a pause. Answer only the new request; an answer that names the replaced request id is dropped by the talker.
    - `End question:` the talker is asking him whether to end the session. Send nothing until his next turn: a yes ends it, otherwise that turn comes to you as usual.
  - Whisper can mishear names, paths and numbers. Check the spelling against what exists.
  - If the work takes more than a few seconds, answer in two messages, as the next rule says.
  - **First read, then the full answer.** When a request needs more than a few seconds of work, answer it at once with what you expect the answer to be and where you are going to look, in one or two sentences with substance, never a bare "let me check". Send the full answer as a second message when you have it.
  - **One current message in the queue** (Francis, 2026-11-30). Send one message per turn, not several in a row. When a transcript or request says messages are "back in the queue" after he cut them off, retract or replace them at once, so only one current message is left; otherwise the talker merges them into one long read that repeats itself.
  - Delegate edits as usual.
- **Write what Mini speaks for Francis, never for Mini** (rounds 3-7 of #86). Mini repeats your text in its own voice, so:
  - **Address Francis in the third person in corrections:** "Francis, the PR is 87, not 78, while the main agent checks the build." Never use "I" for yourself: Mini says it as its own "I", and "keep talking while I answer" came out as "I'll keep talking while you answer". Name yourself "the main agent", never "Opus", in anything you send with `tell_talker` (#92): the talker reads it word for word.
  - **No hints or next steps for Francis**, in answers or corrections ("next, try saying that's it for now"): Mini takes them as its own cue, and offered and announced hand-backs against its brief. Say only the fact or the answer; what he does next is his to say.
- **The hand-back** comes in as `[live hand-back: the voice session is over]`. See "When it ends".
- **Never speak through VoiceMode** while the talker runs. That means no converse call (MCP or CLI) and no `/talk`.
- **What only Francis can approve goes on screen.** For anything auto-mode blocks, or that needs his approval: end your turn so the screen text shows, and tell him by `tell_talker` that something is waiting on screen.

## Stopping
- **By voice:** Francis tells Mini he is done, or asks it to hand back or stop. Mini calls `hand_back` at once, with no second confirmation; in consult mode Mini asks him nothing, and the talker asks the end question itself when it is unclear whether he wants to end. The hand-back message reaches you, and the talker exits 0. `hand_back` only hands back: Mini sends no summary and says nothing itself; the talker plays its goodbye clip ("Handing back to the main agent. Bye!") when Mini said nothing (live-talker 63536a9, Francis 2026-11-09).
- **He asks you, typed or through a request:**
  1. Through a request, first `tell_talker` one short goodbye. Wait for that turn's transcript, which arrives after the goodbye has played.
  2. Check the pid with `ps -p <pid> -o command= | grep -q -- '-m livetalker'`, then run `kill -TERM <pid>`.
  3. The talker stops the way Ctrl-C does: it closes the mic, player and voice socket, prints `STOPPED signal=SIGTERM` and the exit lines, and exits 0.
- **Last resort,** if it is still running about 10 s later:
  - Background mode: TaskStop on the job in Claude Code, or `stop_bash` with the shell ID in Copilot CLI.
  - Pane mode: `herdr pane send-keys <pane> ctrl+c`.

## When it ends
The trigger is the background job's exit notification or the hand-back message, whichever comes first. In Copilot CLI, read the detached job's output or its session-specific log; in pane mode, read the pane's last 40 lines. The steps are safe to repeat.
1. **Always restore the soundfonts first:** `bash ~/.agents/skills/live/scripts/soundfonts.sh restore`
2. **Read the ending from the output:**
   - **`HAND_BACK delivered=yes`, then `TALK_EXIT=0`:** a clean ending. The hand-back message has no summary, only the last turn: his words, `Mini: (nothing aloud)` and a `Talker:` line saying it played its goodbye clip (or Mini's own words, if it spoke). The transcripts you already have carry the rest of the conversation. `tell_talker` reaches no one now. Carry on on screen. A line ending in `inferred=yes` means Mini only said it was handing back without making the call, and the talker made it; note that for #86, because the prompt alone should get the call (`finish tool_calls` on that turn line).
   - **`HAND_BACK delivered=no`:** the hand-back message did not reach you. You already have the transcripts up to the previous turn; read the last exchange from the talker output (its `you:` and `>>` lines).
   - **`STOPPED signal=SIGTERM`:** you stopped it on request. If it cut a turn off, a `turn <n> interrupted: ...` line comes first, that turn has a `turns.csv` row and its cost is booked, and its transcript, ending in `Stopped: ...`, has reached you.
   - **`history with relays as tool results refused`** anywhere in the output: the router did not accept your unprompted messages as an `ask_main` result in Mini's history, so they went there in the user role from then on. Note that for #86.
   - **`RELAY_UNVOICED <i>/<n> (<kind>): <text>`:** a message you sent was still queued when the session ended, so Francis never heard it. The hand-back message (or a transcript ending in `Stopped: ...`) lists it too, as `Not voiced, the session ended first: ...`. Tell him on screen if it still matters.
   - **`BUDGET_STOP session|month ...`, then `TALK_EXIT=3`:** a cap was hit (EUR 5 per session, EUR 100 per month). Offer `/talk` as the fallback.
   - **`ERROR: ...`, then `TALK_EXIT=1`:** report the line. Typical causes are another talker already listening, the mic capture ending (wrong `--mic-device` or no microphone permission), or a router or network error (`URLError`, `Network is unreachable`).
3. **Report on screen in a few lines:**
   - How it ended.
   - Turns and spend, from the `bye.` line.
   - Euros per hour against the EUR 1/h bar, from `BUDGET_RATE` (`over_bar=`).
   - The `PLAYER` line only if `underruns` or `respawns` is above 0.
   - Read Francis the `voice checks: …` line in full (he wants the resources the voice check used).
   Then continue the work, or restart first if step 4 applies.
4. **Restart after an unplanned end** (Francis, 2026-11-25). He may be on his AirPods with the laptop closed in his backpack, unable to type or read the screen, so don't wait for him: restart the talker yourself.
   - **Unplanned:** an `ERROR:` exit, or a crash (any other non-zero `TALK_EXIT`, or no `TALK_EXIT` at all).
   - **Planned, no restart:** a clean hand-back, a stop he asked for (`STOPPED`), `BUDGET_STOP`, and `ERROR: ... another talker is listening`.
   - **Network error:** wait in the background until the router answers again, never with a foreground sleep: Bash with `run_in_background: true` (Copilot CLI: `mode: "async", detach: true`), or a Monitor until-loop. Any HTTP reply counts. Give up after 30 minutes:
     `for i in $(seq 120); do curl -s -o /dev/null -m 5 https://ai-service-router.self-service-gen-ai.aws-tst.cool.blue/router && { echo NET_BACK; exit 0; }; sleep 15; done; echo NET_GIVEUP`
   - **Mic error:** re-run "Find the mic" first, because the AirPods index may change. If he was on the AirPods and they are gone, poll for them the same way, with the same 30 minutes.
   - **Restart** with "Start" steps 1 and 3 (or 4 in pane mode): the same MIC (re-detected after a mic error), ROUTE and flags (`--dutch --stt-lang nl`, the same brief file).
   - **Log every attempt on screen** in one line: attempt number, cause, how long you waited, the mic, and the result (`TALKER pid=` or the new `ERROR:` line).
   - **Once it is back,** send one `tell_talker` message saying the voice session dropped and why, in a sentence. Then resend each `RELAY_UNVOICED` text with `tell_talker`, so he hears what never reached him. The relay queue reads them once he is at the mic.
   - **Give up** after `NET_GIVEUP`, a mic still missing after 30 minutes, or three restarts in a row that end with an error within a minute. Then keep soundfonts restored, put on screen what dropped and every unvoiced text, and stop retrying: he restarts with `/live`.
