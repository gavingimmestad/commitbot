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
      - uses: actions/checkout@v7
      - uses: gavingimmestad/commitbot@main
        with:
          command: python scripts/refresh.py
          message: "data: daily refresh"
```

| Input | Required | Default |
|-------|----------|---------|
| `command` | yes | |
| `message` | no | `chore: automated update` |
| `dry-run` | no | `false`. Set `true` to run the command and report what changed, without committing or pushing |

| Output | Value |
|--------|-------|
| `committed` | `true` if the command changed files and they were committed and pushed, `false` if nothing changed |
| `sha` | the commit that was pushed, or empty if nothing changed |
| `files` | how many files the command changed, `0` if none (also set on a dry run) |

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

Run it inside any git repository. Local commits use your own git identity,
so `user.name` and `user.email` must be set.

To see what it would commit first, without committing or pushing:

```sh
COMMITBOT_DRY_RUN=true bash /path/to/commitbot.sh "python scripts/refresh.py"
```

It prints a diffstat and leaves the changes in your working tree to look at.

A dry run also suits pull requests, where pushing is usually off limits: the
`files` output says whether the refresh would change anything.

```yaml
      - id: preview
        uses: gavingimmestad/commitbot@main
        with:
          command: python scripts/refresh.py
          dry-run: true
      - if: steps.preview.outputs.files != '0'
        run: echo "the refresh would change ${{ steps.preview.outputs.files }} file(s)"
```

## Good to know

- It refuses to run with uncommitted changes or unpushed commits, so it never publishes unrelated work.
  If an earlier step in your workflow creates files, add them to `.gitignore`.
- It needs a checked-out branch. Pull request checkouts are detached, so it refuses to run there.
- If the branch moved while the command ran, it rebases and pushes again, up to three tries. On a
  conflict it fails and keeps the commit locally.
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
