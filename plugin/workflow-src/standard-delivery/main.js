/*
 * standard-delivery main.js: the body of the standard-delivery
 * workflow script. It delivers a request on one working branch: branch
 * facts, a checked plan, questions decided or asked, the working branch,
 * each wave of plan steps with its commit, then validation, with its
 * version check when the plan names version files, and local review as
 * gates (ADR-0037 invariant 2), then the pull request. The run ends at
 * the pull request: once every configured gate held on one commit, it
 * pushes that commit and opens or reuses the pull request, and ends
 * complete naming it. Watching the pull request is
 * the overlord's, not this script's (ADR-0037 decision 4).
 *
 * The phase modules of this directory hold every other function, and the
 * build bundles them, in name order, ahead of this file: gates.js, pr.js,
 * relay.js, review-schema.js and review.js. gates.js and pr.js hold only
 * the hooks of the gate loop and of the pull request step. The planning
 * pass and its check retries are lib/plan.js and lib/checks.js, the scope
 * step lib/scope.js, the code-built briefs lib/briefs.js, the approval
 * rules lib/approvals.js, the tail asks lib/tails.js, the waves
 * lib/workers.js, the commit step lib/commit.js, the runner specs
 * lib/specs.js, the gate loop lib/gates.js, the pull request step
 * lib/pr.js and the run record, the rejected findings block and the run
 * ends lib/record.js.
 * Each opens with the contract of its steps. This file holds the launch reading, the
 * run state, the pass loop and every top-level constant and limit other
 * than maxTitleLength(), which lib/title.js holds.
 *
 * Inputs
 *   args   the Workflow args global, read with lib/args.js as analysis-only
 *          reads it: a string (the request), an object {request, trunk?,
 *          references?, local_review?, draft?, decisions?, attribution?,
 *          answers?, build?, reply?},
 *          or undefined. request, trunk, references, local_review and draft
 *          come from the launch args only. local_review is true or false:
 *          absent means true, so the local review gate is configured unless
 *          the launch turns it off, and any other value stops the run. draft
 *          is true or false: absent means false, so the pull request opens
 *          ready for review unless the launch asks for a draft, and any
 *          other value stops the run. decisions, from the launch args
 *          only, is absent or a list of 1 to maxDecisions() non-blank
 *          strings of at most maxDecisionLength() code points each: the
 *          user's own replies settled before launch, word for word. Any
 *          other value stops the run before any agent call. attribution,
 *          from the launch args only, is {commit?, pr?}, the harness text
 *          for the commit and the pull request: absent means {}, and any
 *          other value stops the run (lib/args.js readAttribution). The
 *          first problem in the order local_review, draft, decisions,
 *          attribution is the one the run stops on. answers and reply
 *          follow the result.js pause contract: answers['round-N'] holds the
 *          reply to round N, and reply answers the first round with no
 *          stored answer, only when answers is present. Round N is the
 *          answerLog length plus 1, so a resume of the same build replays
 *          every earlier round byte for byte. When answers is present, build
 *          must equal BUILD_ID or the run stops at the launch check
 *          (lib/args.js readLaunchInputs). An autonomy key is
 *          never read: the level is the table's default_level until slice 3
 *          (ADR-0037 decision 23).
 *   AUTONOMY_TABLE, BRIEF_SCHEMA, PLAN_SCHEMA  data constants copied in by
 *          the build. SCOPE_SCHEMA, built here by buildScopeSchema
 *          (lib/scope.js), is the scope step result schema.
 *
 * Outputs
 *   pauseForUser({resumeArgs, blocks}) when a question needs the user,
 *   otherwise finish({outcome: 'blocked', causes, blocks}), or
 *   finish({outcome: 'complete', blocks, pr}) once the pull request step
 *   ran; see result.js for these shapes.
 *   resume_args is {answers, build} alone: no run record (ADR-0037
 *   decision 2). build is BUILD_ID, the build id the build injects, and a
 *   resume whose build differs stops at the launch check (issue 472).
 *   Every chat message has one shape (issue 460), built in lib/record.js. A
 *   pause is a lead of what happened, then the questions renderQuestions
 *   shows, with the reply line last: a planning pause leads with
 *   describePlanLine(plan) (lib/plan.js), one line, a tail ask with its own
 *   one-line lead (askTail,
 *   lib/tails.js). A run end is its lead, then, when blocked, the Next line, any
 *   later causes and the commit end line, then only the records ADR-0037
 *   decision 3 needs in chat: the branch and its head once a wave ran, the
 *   reversible effects and the taken decisions isShownDecision (lib/record.js)
 *   shows: listed ones and those of no routine kind, one line each. A complete run
 *   names the pull request and its commit, the gates that held and any gate
 *   not configured, the warning when there is one, the run.rejected and
 *   run.undone findings. No message shows a commit list, a criticality or ask
 *   reason line, and no pause shows a taken decision.
 *   The pull request body and comment each carry the one run record
 *   buildRunRecordParts() returns: the reversible effects, the gates, the
 *   run.rejected and run.undone findings, the approvals and the shown taken
 *   decisions, in that order, and no commit list
 *   (ADR-0037 decisions 2 and 3; review findings 1a75f008 and 6f87ce62), each
 *   decision one compact line with no why (issue 506). Each decision is the
 *   same brief once however many passes took it.
 *   No question shows the plan summary or names this run's per-agent
 *   results. When the scope sets limits and a plan path, not a version or
 *   changelog file of versioning, lies outside them, the acceptance is
 *   decided with listed outside_limits: taken, journaled and listed for
 *   veto, never asked for that alone (issue 549). No message names those
 *   paths (lib/paths.js listPlanPaths). Only an irreversible effect, an exact
 *   ask, shows its
 *   text word for word.
 *   Bounded fields (issue 445): every planner, worker and validation
 *   string a message shows comes from a step-schema field with maxLength,
 *   the brief fields of decision-brief-schema.json, the digest, step id,
 *   and effect summary of plan-schema.json, and the
 *   blocker of the plan result, worker, gate edit and validate schemas,
 *   400 code points. The
 *   unbounded agent fields never reach a message: plan.summary reaches
 *   no pull request text either, plan.title only the pull request title
 *   and the wave commit subjects, a step outcome only the pull request body, a worker summary nothing, and
 *   validate failures only the fix prompt. The code-built brief of every
 *   plan, trunk, effect, validation, gate rerun, version and review routing
 *   decision fits BRIEF_SCHEMA with worst-case inputs, holds
 *   unshownBriefText() (lib/plan.js) in each field no message shows, so the
 *   bundle carries no text the user never reads, and the diminishing
 *   returns, escalation and root cluster problems embed no reviewer free
 *   text, only a short finding id and counts. The reviewer's hypothesized_root
 *   and open finding titles of a repeated root cluster, and of a repeating
 *   remediation plan, reach the user only as the encoded pinned text of the
 *   pause (buildFindingsData, lib/briefs.js), whole and never in a brief.
 *   No message cuts an agent value: a value is bounded at its source schema
 *   and shown whole, or it is not shown. Every local review string a
 *   message shows has a bound in REVIEW_SCHEMA, written by the reviewer for
 *   the user: the user_question found, ask and recommendation why 200 and
 *   each option summary 160, blocker 300, field_excerpt 200 and
 *   pattern_category one of P1 to P4. A finding id is 8 to 64 lowercase hex
 *   characters by its schema pattern, so its short id, the first 8, is
 *   whole hex. A break-fix-break stop shows the count of conflicting
 *   findings and no entry, and a rejected finding or undone fix shows its short id alone.
 *   A stop ends the run only on a terminal cause, an agent failure, a lead
 *   action other than approve or fix_cause, so every report, run_again and
 *   answer stop, a size limit (finishOpenQuestions) or the launch check
 *   (issues 457, 549). Every other stop pauses through stopDelivery
 *   (lib/record.js) with step_stop questions, and the reply takes the stopped
 *   step again or plans again. pauseDelivery throws on an ask whose reason
 *   is outside askReasons() (lib/decide.js), so only the Ask Set pauses.
 *   A non-null scope, plan or revise result that fails its check, other
 *   than a planner blocked outcome that gives a reason, goes back to its
 *   agent with the check, up to maxCheckRetries() times
 *   (buildCheckFixPrompt, lib/retry.js); a result still failing then is a
 *   terminal stop with next action report (describeCheckLimit,
 *   lib/retry.js), so a check
 *   slip never asks the user.
 *   Every undecided question, a step_stop, a version question, the fix
 *   limit and the gate rerun limit, resolves through decide() in
 *   buildUndecidedAsk (lib/tails.js), which throws on a take: step_stop and
 *   version_bump_indeterminable surface at every level, and both limit
 *   briefs have strength none.
 *   Each new pass reads the head from its branch step through observeHead
 *   (lib/record.js), the one writer of run.head, before any wave: that commit
 *   equals the facts head by needsBranchReplan, so the pass starts from a
 *   commit made during a pause, or by a commit runner whose relay could
 *   not be read. That read also stamps run.headRound after the last
 *   planning reply.
 *   run.decisions holds the decisions launch arg, [] when absent.
 *   listAnswerEntries(run) (lib/plan.js) puts one settled entry per
 *   decision ahead of run.answerLog, and only the scope, plan, revise and
 *   review prompts read it;
 *   run.answerLog, its rounds and resume_args never hold a decision.
 *   run.open, the open findings of the last usable review, and run.waits,
 *   the waits for an outside service the run made, start [] and 0
 *   (review.js waitForService). run.repeatClusterAsked starts false and
 *   becomes true when the repeated root cluster question is asked, once a
 *   run (review.js requestReviewReplan). run.approachChanged is unset until a
 *   reply to an approach question sets it; true when the latest such reply
 *   picked B (review.js requestReviewReplan, lib/plan.js runPlanningPass).
 *   run.reviewSkip, the skip_reason of a
 *   skipped local review or user-reply when the user skips a blocked review,
 *   is unset until routeLocalReview or askBlockedReview (review.js) sets it.
 *   run.approvals starts [] and changes only through applyApprovalChoices
 *   (lib/approvals.js) at each reply round, so it holds only the destructive
 *   changes the user's own replies approved, never a decision the run took.
 *   No version question plans again: its reply becomes run.versionAnswer
 *   and runs one fix round, and no later version check of the run fails
 *   or asks (lib/gates.js).
 *   Every blocked result carries one Next line as a whole block right
 *   after its first block, and no block carries shorten. A blocked run end
 *   takes a list of causes, {problem, nextAction?} each, never a message:
 *   finishDeliveryBlocked passes them to finish (lib/result.js), which
 *   builds the lead, the Next line nextStepLine(nextAction) and one block
 *   per later cause through buildStopBlocks. Each Next line starts with
 *   'Next:' and points at no cause its lead does not name. A worker, gate
 *   edit or validation result may carry
 *   next_action with outcome blocked: run_again when the cause is outside
 *   the repo and passes with no change, fix_cause otherwise.
 *   One rule covers every step: a null result from any agent() call, an
 *   agent failure, is a cause through describeUnusableResult
 *   (lib/stop.js), with the describeNoResult sentence once and next
 *   action run_again, and a non-null unusable result gets report, as does
 *   a cause whose lead names no reason, a runner command stop and a
 *   synapse-gate denial (issues 481, 498).
 *   run_again gives a line saying nothing in the repo needs a fix and to
 *   run the request again later; fix_cause or no value gives the fix line,
 *   to clear the cause named above, then run the request again. Code alone
 *   sets answer, approve and report, and describeStopAction (lib/stop.js)
 *   holds every action phrase.
 *   A blocked wave says run_again only when every blocked worker does.
 *   Compound rule: a file-changing step passes its own causes to
 *   runCommitStep (lib/commit.js), which stops through stopDelivery with them
 *   and a failed commit's cause after them, so no stop hides another. A
 *   facts, scan, scope, plan or branch stop goes through stopDelivery with
 *   isReplan true, and its reply starts a new pass outside maxReplans();
 *   the launch check alone ends in runDelivery. orderStopCauses
 *   (lib/stop.js) orders causes stably by approve, fix_cause or no
 *   value, answer, report, then run_again, and the first cause gives the
 *   Next line, so it is run_again only when every cause is. A lead
 *   longer than maxBlockedLeadLength() code points has as its compact form
 *   the cutAtBoundary prefix of at most those code points, so it never
 *   cuts mid-word, and the lead of an open question stop is fixed and
 *   short, so the fit keeps the lead and the Next line in every tier and
 *   finish never throws.
 *   An open question stop and a resume across builds are each one cause
 *   with next action answer, so their Next line is nextStepLine('answer'):
 *   run the request again with the answers in it. Once a wave ran, the
 *   branch line names its head and the encoded branch, which
 *   plan-schema.json bounds by maxLength 200 (issue 434). No Next line
 *   offers a pull request from commits a gate did not hold on (issue 444).
 *   Only finishDeliveryComplete, with pr, ends complete, so complete
 *   always means a pull request exists.
 *   Every step- or script-written diagnostic or name a message shows goes
 *   through encodeUntrustedText (lib/result.js), so it shows as quoted JSON
 *   of printable ASCII. A blocked relay of the facts, branch, commit
 *   or pull request step quotes the payload of its last
 *   'blocker: ' line that has one; with none it quotes the first two
 *   non-blank stderr lines, and only a blank or missing stderr says it
 *   gave no reason (describeRelayBlocker). A planner, worker, gate edit or
 *   validation blocker goes through describeReason, and each dirty path a
 *   commit relay names goes through quoteDiagnostic: each made one line and
 *   cut at a sentence or word boundary to maxExcerptLength() code points
 *   first, or to maxReasonLength() through describeReason, with the words
 *   ', shortened' after a cut quote. The blocker of a review stop goes through
 *   quoteDiagnostic with a limit equal to its maxLength 300, so it is made
 *   one line and never cut. Branch names, step ids, reversible effect
 *   summaries and the other review values, the excerpt of a review stop
 *   among them, go through encodeUntrustedText whole, and a scheduling
 *   problem through
 *   toPrintableAscii. JSON.stringify is left only in throw messages, in
 *   questionKey and in the acceptResolution comparison. Planner prose
 *   written for the user is not encoded: the brief fields and verbatim
 *   text lib/brief.js renders, which include an irreversible effect's
 *   text, and digest.change in the planning pause lead, show as
 *   written. That is the residual ADR-0037 records (Risks, step text in a blocked
 *   message, (b)).
 *   A local review question is the reviewer's own: the review returns
 *   finding_id and user_question, with the reviewer's gate. decide() reads
 *   a brief built in code from the reviewer's option ids, recommendation,
 *   strength and gate, per decision-autonomy.md (Review Calls): it takes an
 *   agreed call that is reversible and not architectural, at the levels
 *   whose cell is auto, and asks every other one. A take never pauses: the
 *   final message lists the call by its short finding id with the encoded
 *   ask and chosen summary, the pull request shows that same line, and
 *   the review gate reruns with user_answer decided_by run. An ask pauses
 *   with one line, 'Local
 *   review on commit', the head, the finding's first 8 code points and the
 *   encoded found, then shows that question, the encoded ask, the
 *   reviewer's 2 to 4 options with encoded summaries and its recommendation
 *   and strength with the encoded why. No option and no strength comes from
 *   code (issue 460), and its ask reason comes from decide(). The rerun
 *   review's user_answer.question is that lead and the question, the text
 *   the user saw. A review stop is one line naming the exit and its cause,
 *   the head, the iterations and the open finding count, and at most one
 *   detail line built in code: the count of conflicting findings, the whole
 *   encoded excerpt under a line naming the short finding id and the
 *   category, or the blocker.
 *
 * Invariants
 *   contractRows() in contract.js is the executable home of the step
 *   rules: one row per rule, each naming the check that enforces it, and
 *   one test per row in tests/workflow-scripts/standard-delivery.test.mjs.
 *   A check is a function of the built script, not of this file: it can
 *   live in any module. The build never bundles contract.js, so the rows
 *   never reach the built script.
 *   Every top-level const of the workflow is in this file. A module holds
 *   only function declarations, or the build fails naming it, so the
 *   module order cannot change what runs.
 *   A pass is one runDeliveryPass call. It ends with {result}, the run
 *   result, or {replan}, the data the next pass plans from.
 *   A pass starts at launch, after a needs_replan wave, after a branch
 *   step that switched branch or commit, after a taken local review
 *   escalation or root cluster, after a reply to a tail ask other than a
 *   local review question or a version question, or after a reply to a
 *   stop with isReplan true. A reply to a facts, scan, scope, plan or
 *   branch stop keeps the review its pass planned from
 *   (keepReplanReview, lib/plan.js), and a reply to a local review stop that plans again carries that
 *   review (review.js). Every pass starts with the facts step,
 *   so every planner call follows the facts of its own pass (ADR-0037
 *   invariant 3). Then the scope step (lib/scope.js) runs once, after the facts
 *   step and the scan and before planning, and again after each reply round
 *   of the pass unless the reply settled the shown plan acceptance
 *   (lib/plan.js). Its checked scope reaches only the plan and revise prompts
 *   and the plan acceptance check of its pass.
 *   Every step result schema whose fields depend on its outcome, or on
 *   exit_reason for the review, is built by buildTaggedSchema (lib/schema.js)
 *   from one table, which gives both its anyOf branches and its 'Only with'
 *   descriptions: the plan result and revise schemas, the relay, worker,
 *   fix, both validate and review schemas. validateSchema checks the
 *   full schema, so a result that carries a field of another outcome, or
 *   lacks a field its outcome requires, blocks the step that reads it with
 *   that step's malformed or schema message, and no consumer checks the tie
 *   again by hand. A field is required under its outcome only where a
 *   consumer rejected its absence before. The revise schema goes through
 *   the same builder with settled as a shared field, never Object.assign
 *   over a built schema: settled would then be missing from every branch,
 *   so every value would fail. Each agent gets toAgentSchema of the full
 *   schema, the same schema with every anyOf removed, because the Messages
 *   API rejects a tool input schema that has anyOf at its top level.
 *   Labels come only from the pass, the round, the step id, the wave
 *   number, the gate step with its run count (gateLabel), and a check
 *   retry's '-fix-N' suffix on its call's label, N from 1 to
 *   maxCheckRetries() (lib/retry.js), so each is
 *   unique and a resume replays every earlier prompt byte for byte and gets
 *   every earlier result, side effects included, from cache. A commit or
 *   pull request inputs path is the pass's facts file stem, run.factsStem,
 *   and the call label (lib/commit.js buildInputsPath), so it is unique too,
 *   given a faithful facts relay. run.pluginRoot is the plugin_root of the
 *   pass's checked facts relay, and every runner command after the facts
 *   step holds it in place of {plugin-root}, or the placeholder when it is
 *   none (issue 509). The facts command keeps {plugin-root}: no root is
 *   known before the facts script runs (ADR-0037 residual).
 *
 * Why
 *   Delivery transitions cost no model turn when they are code. The git
 *   hard stops live in the committed scripts, so the workflow hands each
 *   script checked inputs and blocks when a relay is missing, malformed or
 *   inconsistent.
 */

const RUN_NOUN = 'delivery';
const RUN_NAME = describeRunNoun(RUN_NOUN);
/** A wave may commit a review record: the design review's record wave runs here (issue 619). */
const RECORD_WRITES = true;
const PLANNER_AGENT = 'hivemind:cerebrate';
const RUNNER_MODEL = 'haiku';
const SCOPE_MODEL = 'sonnet';
const PLANNER_QUESTION_KIND = 'planner_question';
const PLAN_ACCEPTANCE_KIND = 'plan_acceptance';
const TRUNK_STALE_KIND = 'trunk_stale';
const EXTERNAL_EFFECT_KIND = 'external_effect';
const VALIDATION_REMEDIATION_KIND = 'validation_remediation';
const GATE_RERUN_KIND = 'gate_rerun';
const VERSION_BUMP_INDETERMINABLE_KIND = 'version_bump_indeterminable';
const DIMINISHING_RETURNS_EXIT_KIND = 'diminishing_returns_exit';
const PLANNER_ESCALATION_ROUTING_KIND = 'planner_escalation_routing';
const ROOT_CLUSTER_ROUTING_KIND = 'root_cluster_routing';
const REMEDIATION_PLAN_ACCEPTANCE_KIND = 'remediation_plan_acceptance';
const REVIEW_QUESTION_KIND = 'review_question';
const HIGH_SEVERITY_REJECTION_KIND = 'high_severity_rejection';
const STEP_STOP_KIND = 'step_stop';
const REVIEWER_AGENT = 'hivemind:local-reviewer';
const PLAN_RESULT_SCHEMA = buildPlanResultSchema(PLAN_SCHEMA, BRIEF_SCHEMA);
const RELAY_SCHEMA = buildRelaySchema();
const WORKER_SCHEMA = buildWorkerSchema();
const FIX_SCHEMA = buildGateEditSchema();
const VALIDATE_SCHEMA = buildValidateSchema(false);
const VALIDATE_COMMANDS_SCHEMA = buildValidateSchema(true);
const REVIEW_SCHEMA = buildReviewSchema();
const SCOPE_SCHEMA = buildScopeSchema();

function maxReplans() {
  return 3;
}

function maxReviewReplans() {
  return 1;
}

function maxFixRounds() {
  return 3;
}

function maxGateReruns() {
  return 4;
}

function maxReviewIterations() {
  return 10;
}

function maxServiceWaits() {
  return 6;
}

function maxWaitMinutes() {
  return 60;
}

function maxPullRequestTextLength() {
  return 60000;
}

function maxDecisions() {
  return 10;
}

function maxDecisionLength() {
  return 2000;
}

function readDeliveryLaunch(rawArgs) {
  const argsObject = readArgsObject(rawArgs);
  if (!isNonEmptyString(argsObject.request)) {
    return { problem: 'No request was given, so there is nothing to deliver.' };
  }
  const launchInputs = readLaunchInputs(argsObject, RUN_NOUN, BUILD_ID);
  if (launchInputs.problem !== undefined) {
    return launchInputs;
  }
  if (!isGitIdentifier(launchInputs.trunk)) {
    return describeLaunchProblem('The trunk launch arg is not a safe git branch name');
  }
  const reviewInput = readBooleanLaunchArg(argsObject, 'local_review', true);
  const draftInput = readBooleanLaunchArg(argsObject, 'draft', false);
  const decisionsInput = readDecisions(argsObject);
  const attributionInput = readAttribution(argsObject);
  return [reviewInput, draftInput, decisionsInput, attributionInput].find((input) => input.problem !== undefined) ?? { argsObject: argsObject, request: argsObject.request, ...launchInputs, localReview: reviewInput.value, draft: draftInput.value, ...decisionsInput, ...attributionInput };
}

function describeLaunchProblem(reason) {
  return { problem: reason + ', so ' + RUN_NAME + ' did not start.' };
}

/**
 * Returns {value}, the boolean launch arg name, absentValue when it is
 * undefined, or a launch problem for any other value, null included.
 */
function readBooleanLaunchArg(argsObject, name, absentValue) {
  const { [name]: value = absentValue } = argsObject;
  return typeof value === 'boolean' ? { value: value } : describeLaunchProblem('The ' + name + ' launch arg must be true or false');
}

/**
 * Returns {decisions}, the decisions launch arg, [] when absent, or a
 * launch problem when it is not a list of 1 to maxDecisions() decisions.
 */
function readDecisions(argsObject) {
  const decisions = argsObject.decisions;
  if (decisions === undefined) {
    return { decisions: [] };
  }
  return Array.isArray(decisions) && decisions.length > 0 && decisions.length <= maxDecisions() && decisions.every((decision) => isNonEmptyString(decision) && Array.from(decision).length <= maxDecisionLength()) ? { decisions: decisions.slice() } : describeLaunchProblem('The decisions launch arg must be a list of 1 to ' + maxDecisions() + ' non-blank strings of at most ' + maxDecisionLength() + ' characters each');
}

function createRunState(launch) {
  return {
    request: launch.request,
    trunk: launch.trunk,
    references: launch.references,
    localReview: launch.localReview,
    draft: launch.draft,
    decisions: launch.decisions ?? [],
    attribution: launch.attribution ?? {},
    level: resolveLevel(undefined, AUTONOMY_TABLE),
    storedAnswers: readStoredAnswers(launch.argsObject),
    pendingReply: readPendingReply(launch.argsObject),
    answerLog: [],
    answeredKeys: new Set(),
    taken: [],
    reversibleEffects: [],
    approvals: [],
    rejected: [],
    undone: [],
    open: [],
    waits: 0,
    notRunGates: [],
    waveCount: 0,
    pass: 0,
    replans: 0,
    reviewReplans: 0,
    repeatClusterAsked: false,
    branchSwitches: 0
  };
}

async function runDeliveryPass(run, replan) {
  const stopPass = (cause) => keepReplanReview(stopDelivery([cause], run, [], true), replan);
  const checked = await runFactsStep(run);
  if (checked.problem !== undefined) {
    return stopPass(checked);
  }
  const scoped = await runScopeStep(run, checked.facts);
  if (scoped.problem !== undefined) {
    return stopPass(scoped);
  }
  const planned = await runPlanningPass(run, checked.facts, scoped.scope, replan);
  if (planned.plan === undefined) {
    return keepReplanReview(planned, replan);
  }
  const branched = await runBranchStep(run, planned.plan, planned.freshness);
  if (branched.problem !== undefined) {
    return stopPass(branched);
  }
  if (needsBranchReplan(branched.values, checked.facts, planned.plan)) {
    return requestBranchReplan(run);
  }
  observeHead(run, branched.values.commit, planned.plan.branch);
  return runPlanWaves(run, planned.plan, checked.facts);
}

async function runDelivery(rawArgs) {
  const launch = readDeliveryLaunch(rawArgs);
  if (launch.problem !== undefined) {
    return finishDeliveryBlocked([launch], undefined);
  }
  const run = createRunState(launch);
  let replan;
  for (;;) {
    run.pass += 1;
    const passEnd = await runDeliveryPass(run, replan);
    if (passEnd.result !== undefined) {
      return passEnd.result;
    }
    replan = passEnd.replan;
  }
}

return await runDelivery(args);
