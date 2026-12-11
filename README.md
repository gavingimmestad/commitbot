# commitbot

A small commit bot. It runs a command and, if that command changed any files,
commits and pushes them. If nothing changed, it does nothing.

Use it to refresh data files, regenerate docs, update lockfiles, and so on.

## Use it as a GitHub Action

```yaml
name: refresh data
on:
  schedule:
    - cron: "0 6 * * *"
  workflow_dispatch:
permissions:
  contents: write
jobs:
  refresh:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: gavingimmestad/commitbot@main
        with:
          command: python scripts/refresh.py
          message: "data: daily refresh"
```

| Input | Required | Default |
|-------|----------|---------|
| `command` | yes | |
| `message` | no | `chore: automated update` |

| Output | Value |
|--------|-------|
| `committed` | `true` if the command changed files and they were committed and pushed, `false` if nothing changed |
| `sha` | the commit that was pushed, or empty if nothing changed |

Commits are authored by `github-actions[bot]`.

Later steps can act on what happened:

```yaml
      - id: bot
        uses: gavingimmestad/commitbot@main
        with:
          command: python scripts/refresh.py
      - if: steps.bot.outputs.committed == 'true'
        run: echo "pushed ${{ steps.bot.outputs.sha }}"
```

## Use it locally

```sh
bash /path/to/commitbot.sh "python scripts/refresh.py" "data: daily refresh"
```

Run it inside any git repository. Local commits use your own git identity.

## Good to know

- It refuses to run on a dirty working tree, so it never commits unrelated work.
- It needs a checked-out branch. Pull request checkouts are detached, so a run there that
  changes files fails with a clear message. One that changes nothing still passes.
- If the branch moved while the command ran, it replays its commit on top and pushes
  again, up to three tries. If the other changes conflict with its own, it stops and
  fails rather than guess.
- Pushes made with `GITHUB_TOKEN` do not trigger other workflows.
- GitHub disables scheduled workflows in public repositories after 60 days without activity.
- Please follow GitHub's [Acceptable Use Policies](https://docs.github.com/en/site-policy/acceptable-use-policies/github-acceptable-use-policies).
  Automated inauthentic activity is not allowed, which is why there is no "commit anyway" mode.

## Test

```sh
bash test.sh
```

## License

MIT
