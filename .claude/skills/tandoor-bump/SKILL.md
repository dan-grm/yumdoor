---
name: tandoor-bump
description: Bump the pinned Tandoor version end to end (release notes, schema diff, codegen, fixtures, integration tests, docs re-verification) and merge it. Runs headless. Use when asked to update Tandoor or when a `tandoor-bump` issue is open.
argument-hint: "[version]"
---

# Bump Tandoor

Runs headless (scheduled session, nobody to ask) as the normal case: **never wait for input.** Where a step says
stop, comment on the issue and end the run. Follow `CLAUDE.md`; the bump ships through the `ship` skill, so its
rules for branches, checks, code-review, PR and merge apply.

**GitHub only through `gh api` (REST).** `gh pr` and `gh issue` fail in cloud sessions.

## 1. Pick the target

- Argument: that version. Otherwise the newest Tandoor release on GitHub:
  `gh api repos/TandoorRecipes/recipes/releases/latest --jq .tag_name`.
- Current version: `TANDOOR_VERSION`. Same as the target: nothing to do, end with `nothing to bump`.
- **Major version (3.x or higher): stop.** No automatic bump. Comment on the issue (or end with `blocked:` if there
  is none).
- Only the latest 2.x line is supported, so bump to the newest 2.x even if several minors apart.
- Find the open issue labeled `tandoor-bump`:
  `gh api "repos/{owner}/{repo}/issues?labels=tandoor-bump&state=open"` (skip entries with `pull_request`). Use it
  as the issue to close. If there is none, file one titled `build(tandoor): bump to X.Y.Z` with that label.

## 2. Read the release notes

Read the release notes for **every** version between the pinned one and the target
(`gh api "repos/TandoorRecipes/recipes/releases?per_page=100"`, or the changelog in the source). Note what touches
auth, search, recipes, cook logs, meal plans, shopping, books, households or the API in general, and any
removed or renamed endpoints.

## 3. Branch and bump

Branch `build/<issue>-tandoor-<version>` from `origin/main` (see `ship`). Then, in logical commits:

1. Change `TANDOOR_VERSION` and the default image tag in `docker/tandoor/compose.yml`. A test fails if they differ.
2. `docker compose -f docker/tandoor/compose.yml up -d --wait`, then `dart run tool/fetch_schema.dart`. It writes
   `packages/tandoor_api/schema/openapi-<version>.json`; delete the old one.
3. **Diff the old and new schema** (for example `jq -S . old.json > a.json`, the same for the new one, then `diff`).
   List the changed endpoints, parameters and fields. Grep where Yumdoor uses each in `lib/data/` (including
   `lib/data/mappers/`).
4. `dart run tool/generate_api.dart`, then fix compile errors. They should only appear in `lib/data/`; errors
   elsewhere mean a layer rule was broken, so fix the cause. Never edit generated code by hand.
5. `dart run tool/seed.dart --reset` (the seed may need adapting to API changes), then
   `dart run tool/record_fixtures.dart` for the mapper test fixtures. Review the fixture diff.
6. Run the checks from `ship` step 4, including `flutter test --tags integration` against the local Tandoor.
7. Re-verify `docs/TANDOOR_API.md` against the new Tandoor source, especially what `CLAUDE.md` calls out: auth
   (`## Authentication`), search params (`## Recipe search`), meal plans (`## Meal plans`,
   `## Meal plan → shopping list`) and shopping (`## Shopping list`, `## Shopping items`). Check the rest where the
   release notes or the schema diff point. Fix the doc in the same PR and keep its pinned version current.
8. Update the version in `README.md`.

## 4. Stop rules

- **A Tandoor behavior change that needs a product decision** (a feature removed, semantics changed so the
  documented product rules no longer hold, the offline or sharing rules affected): don't guess. Comment the question
  on the issue, add the label `blocked`
  (`gh api repos/{owner}/{repo}/issues/<n>/labels -f "labels[]=blocked"`), and end with `blocked: <question>`.
  Leave the branch pushed if it helps.
- **Integration tests still failing after three rounds** of fix and re-run: same, with the failing tests and what
  you tried in the comment.

## 5. Ship

Run `code-review` at high, open the PR as in `ship` (title `build(tandoor): bump to X.Y.Z`, `Closes #<issue>`),
wait for the required checks (the integration workflow too) and merge. The PR body has three lists:

- **What changed in Tandoor:** relevant points from the release notes and the schema diff.
- **What changed in Yumdoor:** code, seed, fixtures and doc changes, and the `lib/data/` places that use changed API.
- **What to check after updating your server:** what the user should test in the app against their own instance
  (which must be on the new version first).

End with exactly one line: `merged #<pr>: <what changed for the user>`, or `blocked: <reason>` as above.
