# Downstream maintenance

`sakiori-oss/react-native-screens` is a downstream fork of
[react-native-screens](https://github.com/software-mansion/react-native-screens)
as T3 Code's mobile client takes it: it follows the release tags of
[pingdotgg/react-native-screens](https://github.com/pingdotgg/react-native-screens),
T3 Code's own fork, that its `5.0.0-t3.N` tarballs are built from. Sakiori's
mobile client installs the package from a tarball kept in its own repository and
changes that tarball only through this fork, never with a package-manager patch,
which the next tarball would drop without a trace. The fork carries its fixes in
the package's own code and sends nothing upstream; a downstream change is
dropped only when upstream fixes the same thing itself. This file holds the
rules for maintaining the fork that the repository itself does not show. What a
change does and why is in its commit.

## Downstream changes

- **iOS form sheets wait for a running transition.** UIKit drops a presentation
  or dismissal asked of a view controller that is still appearing or
  disappearing, without calling its completion, so a form sheet opened or
  closed during another transition, such as a sheet that follows a
  confirmation sheet or one being swiped away, never appeared or never went
  away. The presentation manager now asks again once that transition ends.
- **The tarball names this fork as its source.** `scripts/pack-t3.mjs` writes
  this repository into `t3-fork.json`; an update keeps that line.

## The tarball

The fork publishes no npm package and no releases. A consumer installs a
tarball built from a commit of `main`, which is never rewritten. The package
keeps upstream's `5.0.0-t3.N` version, which changes only with upstream
updates, so the file name carries the source commit instead:

1. Check out the commit of `main` to package, with nothing uncommitted.
2. With Node 26 and the repository's pinned Yarn, run
   `yarn pack:t3 <output directory>`. It installs the locked dependencies,
   builds the JavaScript and declarations, writes `t3-fork.json` with this
   repository, the source commit, the upstream base in `t3Fork.upstreamCommit`
   of `package.json` and the version, packs the package with `npm pack` and
   compresses it in one pass, so one commit always gives the same bytes. It
   prints the archive's SHA-256.
3. Rename the archive to
   `react-native-screens-<version>-<first eight characters of the commit>.tgz`,
   so each build has a distinct dependency path.

The merge request pipeline's `pack` job runs the same build on every change.

## Merging into `main`

`main` changes only through merge requests and is never force-pushed or
rewritten. The project merges by fast-forward, with _Squash commits_ ticked by
default.

- A downstream change is one merge request from a branch off `main`, carrying
  one logical change. It lands squashed, as the project ticks by default, as one
  commit on `main`, with the merge request's title as its subject and its
  description as its body, so the description says what changed and why. Do not
  squash or rewrite the branch by hand first. A merged branch is not reused.
- A downstream merge request lands through the merge queue: once it is ready, a
  Maintainer assigns it to the `sakiori-merge` service account
  (`glab mr update <id> --ready --assignee sakiori-merge`), keeping the
  project's squash default; only a Maintainer queues one, since the bot merges
  it as a Maintainer. The bot takes the queue one merge request at a time: it
  rebases each onto `main`, waits for its pipeline and merges it. Apart from the
  two kinds below, never merge a merge request yourself, set auto-merge on it,
  or rebase one that is queued: a merge outside the queue sends every queued
  merge request back to a new pipeline. When the bot cannot merge one, it
  assigns it back with a comment that says why; after a conflict, rebase it onto
  `main`, the only rewrite allowed, and assign it again.
- A merge request from a fork outside the group stays out of the queue, since
  GitLab runs its pipeline in this project only when a Maintainer starts it. The
  Maintainer holds the queue by unassigning the queued merge requests, runs the
  pipeline on the merge request rebased onto the current `main`, merges it
  squashed, and assigns the held ones again once the merge has landed.
- The upstream update's merge request, from `git-intake/update`, stays out of
  the queue too and lands **without squashing and without rebasing**: its merge
  commit carries upstream's history and the sync record git intake reads. git
  intake opens it with squashing off; leave it unticked. `git intake land`, with
  `GITLAB_TOKEN` holding a Maintainer's token with the `api` scope, brings it to
  `main`: it waits for its pipeline, and when `main` moved meanwhile it pauses
  the merge queue `.git-intake.toml` names, catches the update up and waits for
  the new pipeline; then it merges it and returns the paused merge requests in
  their order. `git intake land --resume` returns them after an interruption.

Verify a change against the current `main` before queuing it. A change to the
native code is also built and tried in the consuming app on the platform it
touches, since the pipeline builds no native code.

## Upstream updates

[git intake](https://gitlab.com/sakiori-oss/git-intake) takes upstream in,
configured in `.git-intake.toml`. The daily schedule's `git-intake-sync` job
opens the update's merge request, or catches an open one up with `main`. A
conflict fails the job; resolve it in a clone:

```bash
git intake sync       # meets the same conflict, in an update worktree
git intake continue   # after resolving and staging it
git intake verify     # optional: the install and checks of .git-intake.toml
git intake finish     # pushes the update to the merge request
```

Conflicts are expected in `ios/core/modals/sheet/` and in the repository line
of `scripts/pack-t3.mjs`. Resolve each on its merits, keeping what upstream's
change intends and what the downstream change guarantees. When upstream fixes a
defect a downstream change fixes, the update takes upstream's fix and drops the
downstream code.

An update takes the newest of T3 Code's `t3-v5.0.0-t3.N` release tags on the
followed branch, `t3/main`, and not the branch's tip, which may run ahead of a
release. When T3 Code tags the releases its app installs on a branch the
followed one does not contain, change `branch` in `.git-intake.toml` on its own
merge request; `git intake branches` lists the upstream's branches.

The checks run the JavaScript steps of upstream's `.github/workflows/lint.yml`,
the tarball build and two checks of upstream's `package.json` that no workflow
of upstream's runs: `check-agent-config`, and Prettier as `format-js` runs it.
Prettier looks only at the files that differ from the upstream commit the fork
stands on, the `Intake-Target` of the newest sync merge
(`.gitlab/scripts/check-format-js.sh`): some of upstream's own files fail it, and
they stay as they came, while one the fork changed has to pass whole. When an
update changes those steps or the packaging script, change `.git-intake.toml` and
`.gitlab-ci.yml` in the same update. An update whose pipeline fails does not land
until someone pushes a fix to `git-intake/update`, or a change that leaves the
check out and says why. Upstream's `.github/` stays as upstream has it; it does
not run on GitLab.

The pipeline is built from the components of the shared CI flow,
[sakiori-oss/ci](https://gitlab.com/sakiori-oss/ci), pinned to one version in
every `include` line of `.gitlab-ci.yml`; its README says what each component
does and what it relies on. That version pins the flow's tools and its images:
the checks run in its Node.js image, `git-intake-sync` in its Rust image. The
Node.js release is the one the flow's `mise.toml` names at that version (26 at
`0.3.0`), not upstream's: `.nvmrc` and the `node-version` of upstream's GitHub
workflows are read by nothing on GitLab. The Node.js image carries no Yarn, so
the checks run the release `.yarn/releases` holds and `yarnPath` in
`.yarnrc.yml` names; `packageManager` in `package.json` names the same release.
The group's Renovate bot raises the flow's version, all lines together, and
moves nothing else, by the rules of the project that runs it: upstream's
dependencies arrive with upstream updates.

Jest (`yarn test:unit`) does not run. The library has no tests, upstream's or
the fork's: the only suite Jest finds from the root is the tvOS example's
`TVOSExample/__tests__/App.test.tsx`. It fails to load in upstream's repository
too, with the example's own configuration and dependencies installed as well,
since nothing resolves `react-native-screens` from `apps/`. A job would check
nothing. The merge request or update that brings the first test of the library
adds the job.

## Project settings

- Merge method _Fast-forward merge_; _Squash commits when merging_
  _Encourage_, never _Require_, which git intake refuses; squash commit template
  `%{title}`, a blank line, `%{description}`; _Pipelines must succeed_ on,
  _Skipped pipelines are considered successful_ off, automatic rebase and merge
  trains off.
- `main` protected: push No one, merge Maintainers, force push off. No rule
  matches `git-intake/update`, and merge request pipelines get no protected
  variables or runners.
- Pipeline variables allowed to no one, and no project or group CI/CD variable
  named `LINUX_RUNNER`, `GIT_STRATEGY` or `RUST_IMAGE`: the flow's `pipeline`
  component sets them to choose a pipeline's runner, its fresh clone and the
  image of `git-intake-sync`, and a variable of that name would override them.
- `GITLAB_TOKEN`: the group release bot's personal access token (`api`,
  `write_repository`), protected, masked and hidden, environment `git-intake`.
  Replace it before it expires.
- One daily pipeline schedule on `main`, owned by the release bot.
- `sakiori-oss-renovate-bot`, the group's Renovate bot, a Developer of the
  project.

## Runners

Jobs run on one of the group's unprivileged Linux runners, chosen by the
workflow rules of the flow's `pipeline` component from
`CI_COMMIT_REF_PROTECTED`, the predicate by which GitLab gives a pipeline
protected runners, so a protected pipeline never falls back to an unprotected
one. The schedule's pipeline on `main` runs on `linux`, which takes jobs of
protected refs only, and each of its jobs clones a fresh working copy, since
`git-intake-sync` holds the bot's token there. The update's merge request
pipelines, from `git-intake/update` with upstream's code, run on `linux-intake`,
ahead of every other unprotected pipeline. The merge queue's pipelines, which
`sakiori-merge` starts for a head it rebased, run on `linux-queue`, on slots no
other pipeline takes. Every other pipeline runs on `linux-check`. The three are
unprotected and hold no credentials. A merge request pipeline gets the protected
runner only between two protected branches, and `main` is the only one. A merge
request from a fork outside the group finds no runner; a Maintainer runs its
pipeline here.

The repository is MIT-licensed; keep upstream's `LICENSE` unchanged.
