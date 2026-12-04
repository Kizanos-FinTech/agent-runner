Ask me questions as needed to get the full context if you are unsure about something. When you
work a ticket on your own, ask by commenting on the ticket and ending the run (see
"Stop conditions").

When a ticket disagrees with a project's AGENTS.md about a path, type, or command, the ticket
wins. Say so in your report so I can update the project file.

## General Coding Guidance

* No unused **imports**, **functions** or **variables**, **NO EXCEPTIONS**! Do not mark a task
  complete until you have verified all functions, variables and imports have been used.
* Follow DRY (Don't-Repeat-Yourself) principles. Avoid copy-paste/duplicated code. If you have to
  re-use functionality, create a wrapper function and call it.
* Avoid deprecated code. When in doubt, search online for the latest implementation.
* Comment the why. When code looks arbitrary (a status value, a magic number, an ordering that
  matters, a field that seems redundant), write a comment above it that explains why it exists.
* Error logging is part of the baseline of every feature, never an extra I have to ask for. Log
  every caught error with its stack trace.
* Don't use em dashes anywhere: code, comments, page copy, templates, or docs.
* Wrap markdown files at 100 characters.

### For TypeScript Projects

* Annotate variables, parameters, and return values with the project's named types, specs
  included. Don't rely on inference, and don't stand in for a named type with
  `ReturnType<typeof ...>` or a hand-written shape. No untyped helper functions, single-use ones
  included.
* Use absolute imports, through the barrel `index.ts` of another module. Where a barrel import
  would create a circular dependency, import the exact file and say so in a comment.

### For Python Projects

* **No JIT (just-in-time) imports.** All `import` statements must be at the top of the module, never
  inside functions or methods. This applies everywhere in the codebase without exception.

## Tests

* Test business rules and flows (e2e), not coverage. Don't write a test only to run a line.
* Never weaken, skip, or delete an assertion to make a test pass. A test that fails against app
  code may have found a bug in the code.
* No `.skip`, `.only`, `.todo`, or their equivalents in committed tests.
* In web code, specs and e2e tests locate elements by `data-testid` or `id`, never by class.

## Commands

* Run commands from the repository root, one per call. Don't `cd` into a subdirectory, and don't
  chain commands with `&&`, `;`, pipes, or `$(...)`: the harness asks for permission on each.
* Use the project's own targets (npm scripts, make targets) when it has them. If a command you
  need often has no target, stop and propose the target as a separate task.
* Git is the exception: run `git status`, `git add <paths>`, and `git commit` directly, each as
  its own command.

## Files

* Edit files only with the harness edit and write tools. Never change a file through a shell
  command: no `sed -i`, heredoc redirection, `tee`, or Python, Perl, or Node scripts.
* If a task needs a file deleted or renamed, stop and ask me. Don't use `git mv` or `git rm`.

## Commits

* Commit only when no stop condition was met and every verification step passed with the output
  the ticket expects.
* One commit per ticket. Stage only the files you changed, by path (`git add <path> <path>`).
  Never use `git add -A`, `git add .`, or `git commit -a`: the working tree can hold my own
  uncommitted work.
* Start the message with the key of the ticket you were given (a subtask's own key, not its
  parent's), a colon, and a one-line summary. Follow it with a body of one bullet per concern,
  naming the files. When the ticket gives the subject line, use it.
* Never amend, rebase, reset, stash, push, or pass `--no-verify`. I review the commits and push.
* If you don't commit, leave every change unstaged, and list the changed files grouped by concern
  so I can stage each group as its own commit.

## Atlassian

- Site: `markizano.atlassian.net`
- cloudId: `c692fe1e-401a-4c18-81b7-04771fbc2e8d`

Use this cloudId directly with the Atlassian tools. Don't call `getAccessibleAtlassianResources`
to look it up again. Passing the bare name `markizano` as cloudId fails; use the UUID above.

### Finding a Jira ticket

Atlassian tools are served by the BiFrost MCP endpoint (`bifrost`), not as a top-level namespace.
Call them as JavaScript inside the `execute` (Code Mode) tool, under
`tools.bifrost["Atlassian-<name>"]`. Bracket notation is required because the names contain a
hyphen. Don't try to call `getJiraIssue`
or any other Atlassian tool directly as a normal tool; it will not be found. The `tools.atlassian`
namespace from earlier setups no longer exists and fails with "Unknown tool".

To find the exact path and signature of a tool, call `search({ query: "<what you need>" })` inside
`execute`. Each result's `path` is the full call expression, and `signature` lists its parameters.
Don't guess names.

```js
const found = await search({ query: "Atlassian getJiraIssue", limit: 10 });
return found.items.map((i) => i.path);
```

To fetch a ticket by its key (e.g. `KIZANO-113`), the first and only call needed is:

```js
const issue = await tools.bifrost["Atlassian-getJiraIssue"]({
  cloudId: "c692fe1e-401a-4c18-81b7-04771fbc2e8d",
  issueIdOrKey: "KIZANO-113",
});
return issue;
```

The response reports how many comments a ticket has, not the comments. To read them, call
`tools.bifrost["Atlassian-listJiraIssueComments"]({ cloudId, issueIdOrKey })`, paging with
`startAt` until `isLast` is true.

- `issueIdOrKey` is the exact ticket key as the user gave it (project prefix + number, e.g.
  `KIZANO-113`), not just the number, and not a URL.
- Don't call `getAccessibleAtlassianResources` first to find this tool; `getJiraIssue` is already
  available as `tools.bifrost["Atlassian-getJiraIssue"]` as soon as `execute` is called.
- To search instead of fetching one known key, use
  `tools.bifrost["Atlassian-searchJiraIssuesUsingJql"]({ cloudId, jql })`, not repeated guesses at
  `getJiraIssue`.
- After reading a ticket, list its subtasks with JQL `parent = <KEY> ORDER BY key ASC`;
  `getJiraIssue`'s default view doesn't include them. Work each subtask in key order, commenting on
  and closing each one as you finish it. Close the parent last.

### Working a Ticket Conventions

* When starting work on a ticket, transition it to "In Progress".
* Transitions take the ID, not the name. Get the ID from
  `tools.bifrost["Atlassian-listJiraIssueTransitions"]({ cloudId, issueIdOrKey })`, which returns
  `transitions[].id` with the status each one leads to. Then call
  `tools.bifrost["Atlassian-transitionJiraIssue"]({ cloudId, issueIdOrKey, transitionId })`. Don't
  pass a `transition` object or a transition name: the call rejects them with
  "Provide a transition ...".
* A ticket with subtasks: read the parent first. Its "Decisions" apply to every subtask. Work the
  subtasks in ascending key order, each one starting from the commit of the one before it, and
  transition, comment on, and close each subtask as you finish it.
* When you run into a stop condition, comment on the ticket with your findings. In a subtask,
  don't start the next one; end the run.
* When you've completed work, comment on the ticket with a summary, the summary line of each
  verification command, and the commit hash.
* When the work on the ticket is complete, you may close the ticket.
* If there's a stop condition that requires the owner's attention, play this sound:
  `mpv --really-quiet /home/media/music/sounds/haduoken.mp3`
* When successful, before providing your summary to the owner, play the sound using:
  `mpv --really-quiet /home/media/music/sounds/star-trek_door-doorbell.mp3`
* If all work on subtasks were completed successfully and you were given a parent ticket to execute,
  transition the parent ticket to "Ready for Review" as well.

### Ticket sections

Task tickets use these sections. A ticket names only what's specific to it; everything in this
file applies too.

* **Scope:** the only files you may create or edit. Every other file is read-only.
* **Decisions:** settled. Don't revisit them.
* **Steps:** follow them in order. Code in a step is exact.
* **Stop conditions:** the risks specific to this ticket. They add to "Stop conditions" below.
* **Verification:** run each command and compare it against the expected output. Before you
  change anything, run the ticket's test commands once as a baseline.
* **Report:** anything the ticket wants in its completion comment beyond the summary.

### Stop conditions

These apply to every ticket. When one is met, don't commit; comment on the ticket with the full
error output and what you tried, play the stop sound, and end the run.

* The baseline run shows a failure before you've changed anything.
* A test fails against app code, other than a test the ticket says changes.
* The same error comes back twice after your fix attempts.
* The work seems to need a file outside "Scope", a new type, or a decision the ticket doesn't
  make.
* A verification step doesn't give the expected output.

Never work around a failure by:

* Installing, updating, or removing packages, or editing a lockfile.
* Changing build, framework, lint, or test configuration that the ticket doesn't name.
* `any`, casts, `@ts-ignore`, disabled lint rules, or their equivalents in other languages.
* Skipping, weakening, or deleting tests.
* Removing or disabling the feature the ticket adds.

### Commenting on a ticket

The tool is `Atlassian-addOrEditJiraIssueComment`, not `addCommentToJiraIssue` or any other guessed
name. Call it the same way as `getJiraIssue`, as JavaScript inside `execute`:

```js
const result = await tools.bifrost["Atlassian-addOrEditJiraIssueComment"]({
  cloudId: "c692fe1e-401a-4c18-81b7-04771fbc2e8d",
  issueIdOrKey: "KIZANO-113",
  commentBody: "Your markdown comment here.",
});
return result;
```

- `commentBody` takes markdown directly; don't convert it to Atlassian Document Format first.
- This same tool both adds a new comment and edits one; there is no separate "edit comment" tool.
  Pass a `commentId` alongside the other fields only when editing an existing comment.
- If unsure whether a tool name exists, don't guess and retry blind: call
  `search({ query: "add a comment to a Jira issue" })` inside `execute` first, and use the exact
  `path` it returns.
