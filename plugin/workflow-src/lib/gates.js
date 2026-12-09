/*
 * gates.js: the gate loop a workflow shares. It holds the validate and fix
 * steps, the version check, the gate rerun, the head check, the gate edit
 * and validate schema builders, the validation prompt sentences and the
 * loop itself. A workflow's own gate ids, names and steps are its hook
 * functions.
 *
 * Inputs
 *   run    the run state of the workflow's main.js. The gates read pass,
 *          head, headRound, trunk, localReview and approvals, and update answerLog,
 *          notRunGates, versionAnswer, rejected and undone. headRound is the
 *          answerLog length at the last head read (observeHead, lib/record.js).
 *          relaySentence is optional, as lib/runner.js reads it.
 *   plan   the accepted plan, from runPlanningPass (lib/plan.js).
 *   facts  the checked facts of the pass, from runPlanWaves (lib/workers.js):
 *          trunk_commit is the base of the version check.
 *   gates  the gate loop state runGates builds: held, notes, runs
 *          (validate, review, fix, headCheck and pr), failures, fixRounds,
 *          reruns, answer and takenReview, which only the review gate sets and
 *          reads (standard-delivery runReviewGate), fixAnswer, which only runFixRound sets
 *          and reads, and slow, the slow test cases of the validation that
 *          last held, [] at the start of each runGates and when it named
 *          none, which buildRunRecordParts (lib/record.js) reads, and cap,
 *          the reason of the first {cap} outcome of the loop, else
 *          undefined, which the pull request step and lib/record.js read.
 *          failures maps a head to the kept failed validation on it:
 *          {status, failures, versionOnly, versionLine}.
 *   The constants of the workflow's main.js this file reads: RUN_NAME,
 *   FIX_SCHEMA, VALIDATE_SCHEMA, VALIDATE_COMMANDS_SCHEMA,
 *   VALIDATION_REMEDIATION_KIND, GATE_RERUN_KIND and
 *   VERSION_BUMP_INDETERMINABLE_KIND. The workflow functions it reads:
 *   maxFixRounds() and maxGateReruns(), the limits, and the hooks
 *   configuredGateIds(run), the gates the launch configures in run order,
 *   runGateStep(stepId, run, plan, facts, gates), the one dispatch of a gate
 *   step and of the pull request step 'pr', and
 *   listNotConfiguredGateLines(run), the notRunGates line of each gate the
 *   launch leaves out. Every workflow whose code calls runGates declares
 *   them all. Every other function it reads is a library's, among them
 *   runCommitStep (lib/commit.js), stopDelivery (lib/record.js), askTail
 *   (lib/tails.js) and the briefs of lib/briefs.js.
 *
 * Outputs
 *   runGates(run, plan, facts)  {result} or {replan}: the pull request step
 *          runs inside the gate loop once every required gate holds on the
 *          head.
 *   buildGateEditSchema() and buildValidateSchema(hasCommands, hasVersion)
 *          the FIX_SCHEMA and validate schemas of the workflow's main.js.
 *   gateLabel(stepName, run, count), isRunEnd(outcome),
 *   readGateEditOutcome(result, schema, approvals) and
 *   describePullRequestStop(), the tail of a stop before the pull request,
 *   which a workflow's own gate steps share.
 *   validationTaskSentence(), validationCommandsSentence(),
 *   slowCaseSentence() and validationFixSentence(), the validation prompt
 *   sentences.
 *   A gate step returns {held} with a note when it held, {answer} when the user
 *   answered a review question, {rerun: true} when the user replied to its
 *   stop, {cap: reason} when local review hit a cap, or a run
 *   end, {result} or {replan} (isRunEnd).
 *   The steps, as the workflow's meta.js names them:
 *   Validate a gate, after the last wave. A drone runs validation as its
 *           whole task and edits nothing, on model sonnet: it only runs each
 *           gate command once and reports, plus one read-only
 *           hivemind:bump-type relay when there are version files. The fix
 *           round's drone keeps its own model. No commit runner follows it: a
 *           dirty path it leaves is refused by the next commit runner or by
 *           the dirty check of hivemind:open-plan-pr. When plan.validation_commands is not empty,
 *           the drone runs each of those commands once, from the inputs block,
 *           and VALIDATE_COMMANDS_SCHEMA offers no not_run. When it is empty,
 *           the drone runs the Validation Procedure of definitions.md, and
 *           VALIDATE_SCHEMA keeps not_run, so an empty list never skips
 *           validation. Both prompts carry slowCaseSentence()
 *           and a git block of only plan.base, and both schemas offer
 *           slow, at most 20 cases of at most 200 characters, only under
 *           passed: a case that hit its own time limit in a file the
 *           branch does not change and passed when run once more alone,
 *           the Validation Procedure rule. When plan.versioning.artifact_files is not empty,
 *           the same drone also invokes hivemind:bump-type once with the
 *           version block, the pass's facts trunk_commit as base, the plan's
 *           two versioning answers and the version files, and relays it in
 *           the version field the schema then requires under passed, failed
 *           and not_run. Its stdout parses with versionCheckRoutingSpec()
 *           and passes isConsistentVersionRelay (lib/specs.js). With no version
 *           file the prompt and schema are as before, and no bump-type run
 *           happens.
 *   Record  a failed validation whose failures hold a line that, trimmed,
 *           is record-verify-failed: <path>, <path>
 *           docs/initiatives/<slug>/review-record.md with <slug> words of
 *           lowercase letters and digits joined by single hyphens,
 *           stops the run blocked through stopDelivery before its failures
 *           are kept and before any fix round or decide() call: one
 *           terminal cause, next action report, naming each such record
 *           encoded (checkRecordVerify, issue 619), checked before the
 *           version relay, so a record stop wins over a version relay
 *           problem. A line with any other path is ignored.
 *   Fix     a failed validation resolves through decide(). Each taken round is
 *           a drone that fixes the failures and reports its files, which the
 *           commit runner commits; at maxFixRounds() the run asks. A failed
 *           result is kept for the head it ran on, so when a fix round commits
 *           nothing no validate agent runs again on that head: the next
 *           fix-round decision takes the kept failures. Fix labels count
 *           gates.runs.fix, every fix round of the pass.
 *
 * Version check (issue 457), while run.versionAnswer is unset:
 *   match         the gate holds, its note naming the version.
 *   mismatch      a code-built line naming expected_version and the bump
 *                 joins the command failures, and the fix prompt gets the
 *                 version_files block. A version-only failure runs its fix
 *                 round with no decide() call, counted toward
 *                 maxFixRounds(); at the limit it stops through
 *                 stopDelivery, and the reply resets the round count and
 *                 runs the head check, then validation again. Any other
 *                 failure keeps the fix limit ask.
 *   undetermined, unreadable  the run asks version_bump_indeterminable
 *                 through buildUndecidedAsk, which decide() asks
 *                 table_surface at every level (buildVersionQuestionBrief,
 *                 lib/briefs.js).
 *                 The reply becomes run.versionAnswer and runs one fix round
 *                 with the version_files and user_answer blocks, outside
 *                 decide() and the round limit, and never starts a new pass.
 *   Once run.versionAnswer is set, no later version check of the run fails
 *   or asks, and the gate note says the version is as the user replied. No
 *   version path plans again.
 *
 * Invariants
 *   A contractRows() check is a function of the built script, not of
 *   main.js: the build bundles this library into it, so a row can name a
 *   function of this library.
 *   Validation edits nothing.
 *   A null gate result reads through describeUnusableResult (lib/stop.js),
 *   next action run_again, and readGateEditOutcome passes its agentFailure
 *   mark on; any other unusable result, a malformed version relay among
 *   them, gets report. A blocked validation or fix round whose blocker
 *   gives no reason is report too (readBlockerAction), a blocked fix
 *   round is typed through readGateHold (lib/approvals.js) with run.approvals,
 *   its approve cause holding the {stepId 'fix', category, item} of each
 *   hold, and a blocked version relay takes readRelayAction (lib/runner.js).
 *   The fix prompt carries the approvals block only when run.approvals is
 *   not empty. A fix round hold stops with isReplan false, so the reply
 *   reruns the gate, and its next fix round carries the approvals. A reply
 *   to any fix round stop, A or B, is kept as gates.fixAnswer, and the
 *   next fix round of the pass alone carries it as user_answer, so a kept
 *   change stays refused; a version reply's user_answer takes its place.
 *   The fix step reads its result before the commit and passes its
 *   cause, if any, to runCommitStep (lib/commit.js), which stops with every
 *   cause through stopDelivery with isReplan false, so a commit stop never
 *   hides a step cause; a stop it returns is returned as is. A null fix
 *   result ends the run, and any other fix round stop goes through
 *   stopDelivery as below. A blocked,
 *   malformed or unusable validation or version relay goes through
 *   stopDelivery (lib/record.js) with isReplan false: a terminal cause, an agent
 *   failure and a report or run_again lead end the run blocked, and only an
 *   approve or fix_cause lead asks. A user_answer fix prompt carries the
 *   reply in a data block and not the resume note, and takes
 *   run.relaySentence through addRelaySentence (lib/runner.js), which
 *   leaves it unchanged when that is unset.
 *   The head read keys on the reply round (issue 457): the head is unread
 *   exactly when run.headRound is behind run.answerLog.length, whatever
 *   route the reply took. Before validation or the pull request step, an
 *   unread head runs one head check: runCommitStep (lib/commit.js) with an
 *   empty file list and label head-P-N, N counting gates.runs.headCheck,
 *   which clears the kept failures, so validation runs again with the next
 *   count. A run end it returns is returned as is, a refusal of it is a
 *   commit-script refusal and ends the run, and a reply to its own stop
 *   leaves the head unread, so the loop reads again. Local review ends
 *   with its own head read, its commit runner the same empty-list molt
 *   run, so no head check precedes it. A gate holds only on a read head.
 *   A head the check saw move goes through the gate rerun below; else the
 *   same step runs again.
 *   A gate holds only for the commit its step ended on, read from the commit
 *   runner's routing line; validation, which has no commit runner, ends on the
 *   head it ran on. The configured gates run in configuredGateIds() order,
 *   and a gate that already holds on the
 *   head is not run again. When a step ends on a commit other than the head the
 *   gates last checked, the run goes back to the first gate: each gate that
 *   held on an earlier commit runs again. Each such going back resolves once
 *   through decide() kind gate_rerun, and after maxGateReruns() of them it
 *   returns {cap: reason}. The pull request step runs only when every
 *   required gate (requiredGateIds) holds on the head, as the last step of
 *   the gate loop, under label pr-P, then pr-P-N with N counting
 *   gates.runs.pr.
 *   Cap mode (issue 549): the first {cap} outcome, from a gate step or
 *   the gate rerun, sets gates.cap, and later ones keep it. From then the
 *   required gates are the configured gates less local review: validation
 *   still runs first on the head, local review never runs again, then the
 *   pull request step runs, its body naming the cap and the open findings.
 *   The validation fix limit still asks.
 *   A question after the last wave pauses through askTail (lib/tails.js).
 *   Nothing is pushed before every required gate holds on one commit.
 *
 * Why
 *   A gate holds only on a commit, so one loop decides which gate runs next
 *   from the head each step ends on. Every workflow that gates a branch
 *   before its push runs the same loop, so it lives in one place, and each
 *   workflow names its own gates and steps through its hooks.
 */

function gateLabel(stepName, run, count) {
  return stepName + '-' + run.pass + '-' + count;
}

function buildGateEditSchema() {
  return buildTaggedSchema({
    tag: 'outcome',
    properties: {
      outcome: { type: 'string', enum: ['complete', 'blocked'], description: 'complete when done. blocked when it cannot be.' },
      blocker: buildBlockerProperty('Why the task cannot be done'),
      next_action: buildNextActionProperty(),
      files: { type: 'array', description: 'Every path you created, edited or deleted, relative to the repository root.', items: { type: 'string' } },
      stage: buildStageProperty(),
      destructive: buildDestructiveListSchema(describeHeldChanges())
    },
    required: ['outcome', 'files'],
    variants: { complete: { required: [], optional: [] }, blocked: buildBlockedVariant() }
  });
}

function describeNoValidationCommands() {
  return 'the project documents no validation commands';
}

function buildValidateSchema(hasCommands, hasVersion) {
  const notRun = hasCommands ? '' : ' not_run when ' + describeNoValidationCommands() + '.';
  const spec = {
    tag: 'outcome',
    properties: {
      outcome: {
        type: 'string',
        enum: ['passed', 'failed', 'blocked'],
        description: 'passed when every command passes. failed when any fails.' + notRun + ' blocked when one cannot run.'
      },
      failures: { type: 'string', description: 'Each failing command with its failure output, each record-verify-failed: line word for word.' },
      slow: { type: 'array', maxItems: 20, description: 'Each test case that passed only when run once more alone.', items: { type: 'string', maxLength: 200 } },
      blocker: buildBlockerProperty('Which command cannot run and why'),
      next_action: buildNextActionProperty()
    },
    required: ['outcome'],
    variants: {
      passed: { required: [], optional: ['slow'] },
      failed: { required: ['failures'], optional: [] },
      blocked: { required: [], optional: ['blocker', 'next_action'] }
    }
  };
  if (!hasCommands) {
    spec.properties.outcome.enum.splice(2, 0, 'not_run');
    spec.variants.not_run = { required: [], optional: [] };
  }
  if (hasVersion) {
    spec.properties.version = { ...buildRelaySchema(), description: 'The hivemind:bump-type relay.' };
    Object.keys(spec.variants).forEach((value) => spec.variants[value][value === 'blocked' ? 'optional' : 'required'].push('version'));
  }
  return buildTaggedSchema(spec);
}

function hasVersionFiles(plan) {
  return plan.versioning.artifact_files.length > 0;
}

function isRunEnd(outcome) {
  return outcome.result !== undefined || outcome.replan !== undefined;
}

function readGateEditOutcome(result, schema, approvals) {
  if (!validateSchema(schema, result).ok) {
    return { ...readUnusableEdit(result), files: [] };
  }
  if (result.outcome === 'blocked') {
    return { status: 'blocked', reason: describeReason(result.blocker), files: result.files, ...readGateHold(result, approvals) };
  }
  return { status: 'complete', files: result.files };
}

function describeValidationTask(work) {
  return 'This is a validation task, not a Worker Self-Check. Its whole task: ' + work + '.';
}

function validationTaskSentence() {
  return describeValidationTask('the Validation Procedure of ${CLAUDE_PLUGIN_ROOT}/governance/definitions.md');
}

function validationCommandsSentence() {
  return describeValidationTask('run each command of the inputs block once, in order and in the foreground');
}

function slowCaseSentence() {
  return 'A test case that hits its own time limit in a file the branch does not change from the git block base runs once more alone: if it passes, it counts as passed and goes in slow.';
}

function validationFixSentence() {
  return 'This is a validation fix task: the task is one fix round for the run\'s failed validation.';
}

/**
 * Returns the tail of a stop before the pull request, also read by
 * standard-delivery review.js.
 */
function describePullRequestStop() {
  return ', so ' + RUN_NAME + ' stopped before the pull request.';
}

function versionCheckSentence() {
  return 'The hivemind:bump-type run is part of this validation task: invoke the skill once with the version block as inputs, and relay it in the version field.';
}

function buildValidatePrompt(plan, trunkCommit) {
  const commands = plan.validation_commands;
  const lines = ['Run the project\'s validation on the checked-out working branch.', commands.length === 0 ? validationTaskSentence() : validationCommandsSentence(), runnerReadOnlySentence(), slowCaseSentence()];
  const blocks = commands.length === 0 ? [] : [formatDataBlock('inputs', { commands: commands })];
  blocks.push(formatDataBlock('git', { base: plan.base }));
  if (hasVersionFiles(plan)) {
    lines.push(versionCheckSentence());
    blocks.push(formatDataBlock('version', { base: trunkCommit, bump_trigger: plan.versioning.bump_trigger, no_bump_match: plan.versioning.no_bump_match, version_files: plan.versioning.artifact_files }));
  }
  return lines.concat('', blocks).join('\n');
}

function selectValidateSchema(plan) {
  const hasCommands = plan.validation_commands.length > 0;
  return hasVersionFiles(plan) ? buildValidateSchema(hasCommands, true) : hasCommands ? VALIDATE_COMMANDS_SCHEMA : VALIDATE_SCHEMA;
}

function readValidateOutcome(result, schema) {
  const step = 'The validation step';
  if (!validateSchema(schema, result).ok) {
    return describeUnusableResult(step + ' returned no usable result' + describePullRequestStop(), result);
  }
  if (result.outcome === 'blocked') {
    const reason = describeReason(result.blocker);
    return { problem: step + ' was blocked' + describePullRequestStop() + ' ' + reason.charAt(0).toUpperCase() + reason.slice(1), nextAction: readBlockerAction(result.blocker, result.next_action) };
  }
  const validation = { status: result.outcome, failures: result.failures, slow: result.slow };
  if (Object.hasOwn(result, 'version')) {
    validation.versionRelay = result.version;
  }
  return validation;
}

function checkVersionRelay(relay) {
  const step = 'The version check of the validation step';
  if (relay.outcome === 'blocked') {
    return { problem: step + ' was blocked' + describePullRequestStop() + ' ' + describeRelayBlocker(relay.stderr, true), nextAction: readRelayAction(relay.stderr) };
  }
  const values = readRelayedLines(relay, versionCheckRoutingSpec());
  if (values === undefined || !isConsistentVersionRelay(values)) {
    return describeUnusableResult(step + ' returned malformed routing lines' + describePullRequestStop(), relay);
  }
  return { values: values };
}

function describeVersionLine(cause, target) {
  return 'Version check: ' + cause + ' Set each file of the version_files block ' + target + '.';
}

function describeVersionMismatch(values) {
  const cause = values.verdict === 'bump_required' ? 'The commits call for a ' + values.bump_type + ' bump of the trunk version ' + values.trunk_version + '.' : 'The commits call for no version bump.';
  return describeVersionLine(cause, 'to version ' + values.expected_version);
}

function describeVersionQuestionLine(values) {
  const cause = values.version_check === 'unreadable' ? 'The check cannot read one version from the version_files block.' : 'The commits since the trunk do not settle the version bump.';
  return describeVersionLine(cause, 'as the reply in the user_answer block says');
}

function describeValidateNote(validation, plan, run) {
  const note = validation.status === 'passed' ? 'passed' : 'not run, ' + describeNoValidationCommands();
  if (!hasVersionFiles(plan)) {
    return note;
  }
  return run.versionAnswer === undefined ? note + ', version ' + validation.version.expected_version : note + ', version as the user replied';
}

/**
 * Returns the validation with the version check applied: {problem} for an
 * unusable version relay, {question} with the routing values for
 * undetermined or unreadable, else the validation with version set to the
 * values, and on a mismatch status failed, the version line joined to the
 * failures and versionOnly. A kept failure or a set run.versionAnswer skips
 * the check.
 */
function applyVersionCheck(validation, run) {
  if (validation.versionRelay === undefined || run.versionAnswer !== undefined) {
    return validation;
  }
  const checked = checkVersionRelay(validation.versionRelay);
  if (checked.problem !== undefined) {
    return checked;
  }
  const values = checked.values;
  if (values.version_check === 'undetermined' || values.version_check === 'unreadable') {
    return { question: values, status: validation.status, failures: validation.failures };
  }
  if (values.version_check === 'match') {
    return Object.assign(validation, { version: values });
  }
  const versionLine = describeVersionMismatch(values);
  const isFailed = validation.status === 'failed';
  return { status: 'failed', failures: isFailed ? validation.failures + '\n\n' + versionLine : versionLine, versionOnly: !isFailed, versionLine: versionLine };
}

function buildFixPrompt(fix, plan, run) {
  const lines = [
    'Fix the failed validation in the failures block below.',
    validationFixSentence(),
    boundarySentence(),
    dataBlocksSentence(describeApprovalsHome(run.approvals, fix.userAnswer === undefined ? undefined : 'The reply in user_answer')),
    '',
    formatDataBlock('failures', fix.failures)
  ];
  if (fix.versionLine !== undefined) {
    lines.push(formatDataBlock('version_files', plan.versioning.artifact_files));
  }
  if (fix.userAnswer !== undefined) {
    lines.push(formatDataBlock('user_answer', fix.userAnswer));
  }
  lines.push(formatDataBlock('plan_summary', plan.summary), formatDataBlock('git', { branch: plan.branch, base: plan.base, trunk: run.trunk }), ...listApprovalsBlock(run.approvals));
  return lines.join('\n');
}

function describeFixCause(edit) {
  const cause = { problem: 'The validation fix round was blocked, so ' + RUN_NAME + ' stopped: ' + edit.reason, nextAction: edit.nextAction, agentFailure: edit.agentFailure };
  if (edit.nextAction === 'approve') {
    cause.holds = edit.holds.map((hold) => ({ stepId: 'fix', ...hold }));
  }
  return cause;
}

async function runFixRound(run, plan, fix, gates) {
  phase('Fix');
  gates.runs.fix += 1;
  const count = gates.runs.fix;
  const round = fix.userAnswer === undefined && gates.fixAnswer !== undefined ? { ...fix, userAnswer: gates.fixAnswer } : fix;
  gates.fixAnswer = undefined;
  const prompt = (round.userAnswer === undefined ? addResumeNote : addRelaySentence)(buildFixPrompt(round, plan, run), run);
  const result = await agent(prompt, droneOptions(gateLabel('fix', run, count), 'Fix', FIX_SCHEMA));
  const edit = readGateEditOutcome(result, FIX_SCHEMA, run.approvals);
  const stepCauses = edit.status === 'blocked' ? [describeFixCause(edit)] : [];
  const committed = await runCommitStep(run, plan, { files: edit.files, label: gateLabel('fix-commit', run, count), stepName: 'fix' }, stepCauses);
  if (committed.values === undefined) {
    gates.fixAnswer = committed.stopAnswer;
    return committed;
  }
  return { held: false };
}

function listNotRunGate(run, line) {
  if (!run.notRunGates.includes(line)) {
    run.notRunGates.push(line);
  }
}

function hasKeptFailure(run, gates) {
  return Object.hasOwn(gates.failures, run.head);
}

async function runValidateStep(run, plan, facts, gates) {
  phase('Validate');
  const schema = selectValidateSchema(plan);
  const prompt = addResumeNote(buildValidatePrompt(plan, facts.trunk_commit), run);
  const result = await agent(prompt, droneOptions(gateLabel('validate', run, gates.runs.validate), 'Validate', schema, 'sonnet'));
  const validation = checkRecordVerify(readValidateOutcome(result, schema));
  return validation.problem === undefined ? applyVersionCheck(validation, run) : validation;
}

async function askVersionQuestion(run, plan, gates, validation) {
  const asked = askTail(buildUndecidedAsk(VERSION_BUMP_INDETERMINABLE_KIND, buildVersionQuestionBrief(validation.question), run), run);
  if (asked.answer === undefined) {
    return asked;
  }
  run.versionAnswer = asked.answer;
  const versionLine = describeVersionQuestionLine(validation.question);
  const failures = validation.status === 'failed' ? validation.failures + '\n\n' + versionLine : versionLine;
  return runFixRound(run, plan, { failures: failures, versionLine: versionLine, userAnswer: asked.answer }, gates);
}

function stopVersionFixLimit(run, gates, kept) {
  const cause = { problem: 'Validation still fails its version check on commit ' + run.head + ' after ' + maxFixRounds() + ' fix rounds' + describePullRequestStop() + ' ' + kept.versionLine };
  const stopped = stopDelivery([cause], run);
  if (stopped.rerun === true) {
    gates.fixRounds = 0;
  }
  return stopped;
}

/**
 * Returns a failed validation's terminal cause naming each review record of
 * a trimmed failures line record-verify-failed: <path>, else validation.
 */
function checkRecordVerify(validation) {
  const records = (validation.failures ?? '').split('\n').map((line) => /^record-verify-failed: (docs\/initiatives\/[a-z0-9]+(-[a-z0-9]+)*\/review-record\.md)$/.exec(line.trim())?.[1]).filter(Boolean);
  return records.length === 0 ? validation : { problem: 'Record verify failed: ' + records.map(encodeUntrustedText).join(', ') + describePullRequestStop(), terminal: true, nextAction: 'report' };
}

async function runValidateGate(run, plan, facts, gates) {
  const validation = hasKeptFailure(run, gates) ? gates.failures[run.head] : await runValidateStep(run, plan, facts, gates);
  if (validation.problem !== undefined) {
    return stopDelivery([validation], run);
  }
  if (validation.question !== undefined) {
    return askVersionQuestion(run, plan, gates, validation);
  }
  if (validation.status === 'not_run') {
    listNotRunGate(run, 'validation: ' + describeNoValidationCommands() + '.');
  }
  if (validation.status !== 'failed') {
    gates.slow = validation.slow ?? [];
    return { held: true, note: describeValidateNote(validation, plan, run) };
  }
  gates.failures[run.head] = validation;
  if (gates.fixRounds >= maxFixRounds()) {
    return validation.versionOnly === true ? stopVersionFixLimit(run, gates, validation) : replanFromTailAsk(buildUndecidedAsk(VALIDATION_REMEDIATION_KIND, buildFixLimitBrief(run.head), run), run);
  }
  if (validation.versionOnly !== true) {
    const decided = resolveTailDecision(VALIDATION_REMEDIATION_KIND, buildValidationRemediationBrief(run.head, gates.fixRounds + 1), run);
    if (isRunEnd(decided)) {
      return decided;
    }
  }
  gates.fixRounds += 1;
  return runFixRound(run, plan, validation, gates);
}

/**
 * Returns the gates that must hold on the head before the pull request
 * step: the configured gates, less local review once gates.cap is set.
 */
function requiredGateIds(run, gates) {
  return gates.cap === undefined ? configuredGateIds(run) : ['validate'];
}

function resolveGateRerun(run, gates) {
  const staleIds = requiredGateIds(run, gates).filter((gateId) => gates.held[gateId] !== undefined && gates.held[gateId] !== run.head);
  if (staleIds.length === 0) {
    return {};
  }
  if (gates.reruns >= maxGateReruns()) {
    return { cap: 'Commits kept landing after the gates held: they ran again ' + maxGateReruns() + ' times.' };
  }
  gates.reruns += 1;
  return resolveTailDecision(GATE_RERUN_KIND, buildGateRerunBrief(staleIds, run.head), run);
}

async function runHeadCheck(run, plan, gates) {
  gates.runs.headCheck += 1;
  gates.failures = {};
  return runCommitStep(run, plan, { files: [], label: gateLabel('head', run, gates.runs.headCheck), stepName: 'head' }, []);
}

async function runGates(run, plan, facts) {
  const gates = { held: {}, notes: {}, runs: { validate: 0, review: 0, fix: 0, headCheck: 0, pr: 0 }, failures: {}, fixRounds: 0, reruns: 0, slow: [] };
  listNotConfiguredGateLines(run).forEach((line) => listNotRunGate(run, line));
  let checkedHead = run.head;
  let index = 0;
  for (;;) {
    if (run.head !== checkedHead) {
      checkedHead = run.head;
      const rerun = resolveGateRerun(run, gates);
      if (isRunEnd(rerun)) {
        return rerun;
      }
      gates.cap = gates.cap ?? rerun.cap;
      index = 0;
    }
    const gateList = requiredGateIds(run, gates);
    const stepId = index < gateList.length ? gateList[index] : 'pr';
    if (stepId !== 'pr' && gates.held[stepId] === run.head) {
      index += 1;
      continue;
    }
    if (stepId !== 'review' && run.headRound !== run.answerLog.length) {
      const checked = await runHeadCheck(run, plan, gates);
      if (isRunEnd(checked)) {
        return checked;
      }
      continue;
    }
    if (stepId !== 'validate' || !hasKeptFailure(run, gates)) {
      gates.runs[stepId] += 1;
    }
    const ended = await runGateStep(stepId, run, plan, facts, gates);
    if (isRunEnd(ended)) {
      return ended;
    }
    gates.cap = gates.cap ?? ended.cap;
    if (ended.held && run.headRound === run.answerLog.length) {
      gates.held[stepId] = run.head;
      gates.notes[stepId] = ended.note;
    }
    if (ended.answer !== undefined) {
      gates.answer = ended.answer;
    }
  }
}
