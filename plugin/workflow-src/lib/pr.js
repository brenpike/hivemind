/*
 * pr.js: the pull request step a workflow shares. It holds the pull
 * request title and body, the PR runner prompt, the check of its relay,
 * the blocked-push descriptions and the step. A workflow's own comment and
 * its pull request line for a taken decision are its hook functions.
 *
 * Inputs
 *   run    the run state of the workflow's main.js: head, branch, pass,
 *          taken, approvals, reversibleEffects, notRunGates, draft,
 *          pluginRoot, rejected and undone.
 *   plan   the accepted plan, from runPlanningPass (lib/plan.js).
 *          plan.title reaches only the pull request title and the wave
 *          commit subjects, and plan.digest, the step ids, outcomes and
 *          files and the optional plan.closes only the body. plan.summary reaches no pull request text.
 *   gates  the gate loop state of runGates (lib/gates.js): held, notes,
 *          draft and runs.pr, the count of this step's runs in the pass.
 *   The constants of the workflow's main.js this file reads: RUN_NAME and
 *   RELAY_SCHEMA. The workflow functions it reads: maxPullRequestTextLength(),
 *   the limit, and the hooks buildPullRequestComment(run, gates), the
 *   comment text, or undefined when the workflow sends none,
 *   describeGateSkip(run, gateId), the text of a gate the run skipped, else
 *   undefined, and toPullRequestDecision(entry), the taken decision entry the run record of
 *   the pull request texts shows. Every workflow whose code calls
 *   runPullRequestStep declares them all. Every other function it reads is
 *   a library's, among them the title helpers and listCloses of
 *   lib/title.js, buildRunRecordParts and stopDelivery (lib/record.js) and
 *   runRunnerRelay (lib/runner.js).
 *
 * Outputs
 *   runPullRequestStep(run, plan, gates)  {result}: finishDeliveryComplete
 *          naming the pull request, a pause, or a blocked finish, or
 *          {rerun: true} when the user replied to its stop.
 *   neutralizePullRequestText(text)  text in which nothing mentions, closes
 *          or links an issue; other Markdown still renders, a planner code
 *          span among it when kept as written: the one renderer of every
 *          external part of the pull request texts.
 *   renderPullRequestGates(run, gates)  the Gates: part of the run record
 *          (buildRunRecordParts, lib/record.js).
 *   renderPullRequestRecord(run, gates)  the run record parts, each
 *          external one through neutralizePullRequestText, for the body
 *          and a workflow's comment hook.
 *   The step, as the workflow's meta.js names it:
 *   PR      once every required gate held on one commit H, a haiku
 *           synapse runner runs the open-plan-pr command once. The
 *           command carries only --head, --base, --expect-commit H,
 *           --inputs, the path buildInputsPath (lib/commit.js) builds for
 *           the call label, --body-file, the one it builds for that label
 *           and -body, and, only when the comment hook returns a comment,
 *           --comment-file, the one it builds for that label and -comment.
 *           The inputs_file content is the JSON text of only the title the
 *           code builds and draft, true when the launch asks for a draft or
 *           gates.draft is set. The body_file content is the body the code
 *           builds and the comment_file content, a block sent only with
 *           --comment-file, the comment, each the raw text the script reads
 *           whole, so no free text sits in the JSON a runner copies (issue
 *           592). This runner is the only push the workflow
 *           makes, so every push carries --expect-commit. A command value
 *           outside its class (describeCommandStop, lib/runner.js), a body
 *           or comment path whose token passes 64 characters among them, is
 *           a terminal stop before the call. Its stdout parses with
 *           openPlanPrRoutingSpec() (lib/specs.js), head_ref_oid must equal
 *           H, commented must be present exactly when a comment was sent,
 *           and then unequal to created, and the run finishes complete with
 *           pr. The runner call goes through runRunnerRelay, so a transient
 *           block runs once more under pr-P-retry with the inputs, body and
 *           comment paths of that label, and the step checks the words of both
 *           labels before the call. A pull request text over its size limit
 *           and a head_ref_oid other than H are terminal stops. A blocked,
 *           malformed or other unusable relay stops through stopDelivery.
 *           The step makes one runner call: the gate loop runs the head
 *           check after a reply, then this step again under pr-P-N, N from
 *           2, or the gates first when the head moved, so expect_commit is
 *           always a head the run read. The title is the commit type of the
 *           plan classification, the breaking marker, a colon and
 *           plan.title, never the summary, cut at a word only when longer
 *           than maxTitleLength() code points, never inside a bracket the
 *           cut text opened (issue 469) or a code span it opened (issue
 *           709), each double quote then an
 *           apostrophe, each backslash a slash and each lone surrogate
 *           U+FFFD, so the JSON text of the title is the title between two
 *           quotes (issue 592). buildTitleText(plan) gives the
 *           text after the prefix; the plan check refuses a plan whose text
 *           is empty, so the title is never only its type (issue 469). The
 *           body is the closing lines of renderClosingLines(plan), one
 *           Closes line per plan.closes number, then the digest paragraph,
 *           digest.problem then digest.change through renderText with a
 *           blank one left out, then a Steps: line and one line per step,
 *           its id, files and outcome through renderText (issue 506), then
 *           the one run record buildRunRecordParts() returns, every
 *           decision in it one compact line, the question and the chosen
 *           option with no why. No pull request text holds a code fence.
 *
 * Invariants
 *   A contractRows() check is a function of the built script, not of
 *   main.js: the build bundles this library into it, so a row can name a
 *   function of this library.
 *   The pull request body and any comment carry the one run record
 *   buildRunRecordParts() returns. The digest, the step lines and the
 *   external parts of that record reach the pull request texts only
 *   through neutralizePullRequestText(), so an at-mention, issue
 *   reference, URL or HTML in them links, closes or notifies nothing. A
 *   planner code span stays as written, alone or joined in one code span
 *   with a wrapped reference beside it, so it holds no live markup
 *   (issue 683). The
 *   gates and the labels are code-built and stay plain. So are the closing
 *   lines, which open the body, so GitHub links each issue they name as
 *   closed by the pull request (issue 491): each is the fixed text and an
 *   integer the plan check found among the launch references, never
 *   planner text.
 *   The closes check is membership only: which reference the run fixes is
 *   the planner's judgment, and the engine never reads the facts file, so
 *   code does not check that a number names an issue rather than a pull
 *   request; a Closes line naming a pull request closes nothing. The
 *   title stays plain text: GitHub renders titles with code spans only and
 *   takes no mentions from them, and a wrapper would reach the squash
 *   commit subject.
 *   No title, body or comment holds a forbiddenSubjectTexts() string
 *   (lib/commit.js), in any case: code holds this check, not a skill body
 *   the runner may never read, so buildPullRequestTexts makes one a
 *   terminal stop before any push (issue 467). The check reads the
 *   neutralized texts: neutralizing wraps or escapes no character of those
 *   strings, so each stays detectable. A text over
 *   maxPullRequestTextLength() is a terminal stop naming its size; no
 *   shorter form is tried. Harness text run.attribution.pr joins the
 *   body raw, after both checks.
 *   The relay is read through describeUnusableResult (lib/stop.js): a
 *   null result, an agent failure, adds the agent-failure sentence and
 *   next action run_again, and stopDelivery ends the run on it; any other
 *   unusable result, malformed routing lines among them, gets report and
 *   ends the run blocked. The text size and attribution stops are report
 *   too.
 *   A stop names what the run saw of the push: a blocked relay whose
 *   stderr holds a synapse-gate denial (isGateDenial, lib/runner.js) or an
 *   inputs refusal of the open-plan-pr script (isInputsRefusal), each made
 *   before any push, says this step pushed nothing and is report. A
 *   blocked relay whose stderr holds the line pushed: no says the same and
 *   keeps the action readRelayAction gives its blocker, and one holding
 *   pushed: yes says the step pushed commit H. Any
 *   other stop says the run did not see whether it pushed, and that taking
 *   the step again pushes the same commit and reuses a pull request open
 *   on it, since the script pushes --expect-commit and reuses the open
 *   pull request on the pushed commit. Any other blocked relay takes
 *   readRelayAction. isInputsRefusal matches a blocker line of each inputs
 *   file refusal and each validate_program reason of the script, none of
 *   which comes after the push, and a parity test pins it to the script.
 *
 * Why
 *   The pull request is the one push of a run, so its texts and the check
 *   of its head sit in one place, and every workflow that pushes through
 *   open-plan-pr shares them; only its comment and its decision lines are
 *   its own.
 */

/**
 * Returns text with each kept code span as written, each URL, owner/repo
 * reference, issue reference, GH-N reference and at-mention outside them in
 * a single-backtick code span, and every backslash, backtick, [, ], <, >
 * and & elsewhere backslash-escaped, so nothing in it mentions, closes or
 * links an issue, or forms a link or image. Headings and emphasis still
 * render. A kept span is one backtick, non-empty content with no backtick
 * or line break, and one backtick, with no backtick touching either end.
 * A kept span next to a wrapped reference joins it in one code span, so
 * every mention, reference, URL and kept span sits in a code span, and
 * text with no kept span is escaped as before (issue 683).
 */
function neutralizePullRequestText(text) {
  return text.split(/((?<!`)`[^`\r\n]+`(?!`)|(?:https?:\/\/|www\.)[^\s`]+|(?<![\w.-])[\w.-]+\/[\w.-]+#\d+|#\d+|GH-\d+|@[\w-]+(?:\/[\w-]+)?)/i)
    .map((piece, index) => (index % 2 === 0 ? piece.replace(/[\\`[\]<>&]/g, '\\$&') : piece[0] === '`' ? piece : '`' + piece + '`'))
    .join('');
}

function buildPullRequestTitle(plan) {
  const prefix = buildTitlePrefix(plan);
  const text = buildTitleText(plan);
  return (text === '' ? prefix : prefix + ' ' + text).replace(/"/g, '\'').replace(/\\/g, '/').replace(/\p{Cs}/gu, '\uFFFD');
}

/**
 * Returns the status of gateId on the Gates: part: its note and held
 * commit, did not hold for a configured gate with no hold (draft mode,
 * gates.js), the describeGateSkip hook text for a gate the run skipped, or
 * not configured for this run.
 */
function describePullRequestGate(run, gates, gateId) {
  if (!configuredGateIds(run).includes(gateId)) {
    return describeGateSkip(run, gateId) ?? 'not configured for this run';
  }
  return gates.held[gateId] === undefined ? 'did not hold' : gates.notes[gateId] + ', held on commit ' + gates.held[gateId];
}

/**
 * Returns the Gates: part: one line per gate, its name and
 * describePullRequestGate status.
 */
function renderPullRequestGates(run, gates) {
  return ['Gates:', ...gateIds().map((gateId) => '- ' + gateNames()[gateId] + ': ' + describePullRequestGate(run, gates, gateId))].join('\n');
}

function renderPullRequestRecord(run, gates) {
  return buildRunRecordParts(run, run.taken.map(toPullRequestDecision), gates).map((part) => (part.external ? neutralizePullRequestText(part.text) : part.text));
}

/**
 * Returns one plain line Closes #N for each distinct plan.closes number, in
 * plan order. describeClosesProblem refuses a number that is not a launch
 * reference, so each line names a number the launch gave.
 */
function renderClosingLines(plan) {
  return [...new Set(listCloses(plan))].map((number) => 'Closes #' + number);
}

/**
 * Returns the body: the closing lines, the digest paragraph, digest.problem
 * then digest.change through renderText with a blank one left out and the
 * paragraph left out when both are blank, a Steps: line and one line per
 * step, its id, files and outcome through renderText, and the run record.
 */
function buildPullRequestBody(run, plan, gates) {
  const closingLines = renderClosingLines(plan);
  const parts = closingLines.length === 0 ? [] : [closingLines.join('\n')];
  const digest = [plan.digest.problem, plan.digest.change].filter((text) => text.trim() !== '').map(renderText).join(' ');
  if (digest !== '') {
    parts.push(neutralizePullRequestText(digest));
  }
  const stepLines = plan.steps.map((step) => '- ' + renderText(step.id) + ' (' + step.files.map(renderText).join(', ') + '): ' + renderText(step.outcome));
  parts.push(neutralizePullRequestText(['Steps:', ...stepLines].join('\n')), ...renderPullRequestRecord(run, gates));
  return cleanPullRequestText(parts.join('\n\n'), true);
}

/**
 * Returns the stop sentence of a pull request cause: the cause, then the
 * run name and end, what the run saw of the push.
 */
function describePullRequestCause(cause, end) {
  return 'The pull request ' + cause + ', so ' + RUN_NAME + end;
}

function describeNoPush() {
  return ' stopped. This step pushed nothing.';
}

/**
 * Returns {title, body, comment} of the pull request, comment left out when
 * the comment hook returns undefined, or {problem} for a terminal stop.
 */
function buildPullRequestTexts(run, plan, gates) {
  const comment = buildPullRequestComment(run, gates);
  const texts = { title: buildPullRequestTitle(plan), body: buildPullRequestBody(run, plan, gates), ...(comment === undefined ? {} : { comment: comment }) };
  const longNoun = ['body', 'comment'].find((noun) => texts[noun]?.length > maxPullRequestTextLength());
  if (longNoun !== undefined) {
    return { problem: describePullRequestCause(longNoun + ' would be ' + texts[longNoun].length + ' characters, over the limit of ' + maxPullRequestTextLength(), describeNoPush()) };
  }
  const attributedNoun = Object.keys(texts).find((noun) => forbiddenSubjectTexts().some((forbidden) => texts[noun].toLowerCase().includes(forbidden)));
  if (attributedNoun !== undefined) {
    return { problem: describePullRequestCause(attributedNoun + ' would hold an attribution string', describeNoPush()) };
  }
  texts.body += run.attribution?.pr ? '\n\n' + run.attribution.pr : '';
  return texts;
}

/**
 * Returns the words of the open-plan-pr command for label, with
 * --comment-file only when texts holds a comment.
 */
function listPullRequestWords(plan, run, label, texts) {
  const buildPath = (suffix) => buildInputsPath(run, 'pr', label + suffix);
  return ['--head', plan.branch, '--base', plan.base, '--expect-commit', run.head, '--inputs', buildPath(''), '--body-file', buildPath('-body'), ...(texts.comment === undefined ? [] : ['--comment-file', buildPath('-comment')])];
}

/**
 * Returns the PR runner prompt: the inputs_file block holds only the title
 * and draft, and the comment goes raw in a comment_file block when words
 * carry --comment-file.
 */
function buildPullRequestPrompt(words, texts, draft, pluginRoot) {
  const inputs = JSON.stringify({ title: texts.title, draft: draft });
  return ['Open or reuse the PR with the command below.', dataBlocksSentence(), '', formatCommandBlock(buildRunnerCommand('open-plan-pr', words, pluginRoot)), formatFileBlock(words, 6, inputs), formatFileBlock(words, 8, texts.body), ...(words[10] === undefined ? [] : [formatFileBlock(words, 10, texts.comment)])].join('\n');
}

function isInputsRefusal(stderr) {
  return /^blocker: (?:(?:inputs?|title|body|draft|comment) |cannot read the inputs file$)/m.test(stderr);
}

/**
 * Returns the words after the run name of a blocked pull request step: it
 * pushed nothing when refused before the push or when stderr holds the
 * line pushed: no, it pushed head when stderr holds pushed: yes, else
 * unseenPush.
 */
function describeBlockedPush(stderr, head, isUnpushed, unseenPush) {
  if (isUnpushed || /^pushed: no$/m.test(stderr)) {
    return describeNoPush();
  }
  return /^pushed: yes$/m.test(stderr) ? ' stopped after this step pushed commit ' + head + '.' : unseenPush;
}

function describePullRequestBlocker(stderr, head, unseenPush) {
  const isUnpushed = isGateDenial(stderr) || isInputsRefusal(stderr);
  const lead = describePullRequestCause('step was blocked', describeBlockedPush(stderr, head, isUnpushed, unseenPush));
  return { problem: lead + ' ' + describeRelayBlocker(stderr, true), nextAction: readRelayAction(stderr, isUnpushed) };
}

/**
 * Returns {values} of a usable relay, else a stop cause. commented must be
 * present exactly when hasComment, and then unequal to created.
 */
function checkPullRequestRelay(relay, head, hasComment) {
  const unseenPush = ' stopped and did not see whether this step pushed. Taking it again pushes the same commit and reuses a pull request open on it.';
  const stopped = 'so ' + RUN_NAME + unseenPush;
  const stepNoun = 'pull request';
  if (!validateSchema(RELAY_SCHEMA, relay).ok) {
    return describeUnusableRelay(relay, stepNoun, stopped);
  }
  if (relay.outcome === 'blocked') {
    return describePullRequestBlocker(relay.stderr, head, unseenPush);
  }
  const values = readRelayedLines(relay, openPlanPrRoutingSpec());
  if (values === undefined || (values.commented !== undefined) !== hasComment || values.commented === values.created) {
    return describeUnusableRelay(relay, stepNoun, stopped, true);
  }
  if (values.head_ref_oid !== head) {
    return { problem: describePullRequestCause('step reported a head commit other than the commit every gate held on', unseenPush), terminal: true };
  }
  return { values: values };
}

async function runPullRequestStep(run, plan, gates) {
  const texts = buildPullRequestTexts(run, plan, gates);
  if (texts.problem !== undefined) {
    return stopDelivery([{ problem: texts.problem, terminal: true, nextAction: 'report' }], run);
  }
  phase('PR');
  const label = 'pr-' + run.pass + (gates.runs.pr === 1 ? '' : '-' + gates.runs.pr);
  const commandStop = describeCommandStop('pull request', listPullRequestWords(plan, run, label, texts), listPullRequestWords(plan, run, label + '-retry', texts));
  if (commandStop !== undefined) {
    return stopDelivery([commandStop], run);
  }
  const buildPrompt = (callLabel) => addResumeNote(buildPullRequestPrompt(listPullRequestWords(plan, run, callLabel, texts), texts, run.draft || gates.draft !== undefined, run.pluginRoot), run);
  const relay = await runRunnerRelay(buildPrompt, label, 'PR');
  const checked = checkPullRequestRelay(relay, run.head, texts.comment !== undefined);
  if (checked.problem === undefined) {
    return { result: finishDeliveryComplete(run, plan, checked.values, gates) };
  }
  return stopDelivery([checked], run);
}
