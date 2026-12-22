# __NAME__

__DESCRIPTION__

## What it does

TODO: one paragraph a friend can read in 30 seconds. Add a screenshot if there's a UI.

## Prerequisites

- TODO: tools and versions (for example `brew install ...`)

## Setup

```sh
git clone https://github.com/__OWNER__/__NAME__.git
cd __NAME__
cp .env.example .env   # then fill in your own values
```

## Configuration

All personal or machine-specific values live in git-ignored files. Each has a
committed `*.example` template beside it:

| File | Template | What goes in it |
| --- | --- | --- |
| `.env` | `.env.example` | TODO |

## Run

```sh
# TODO
```

## Checks

Every pull request is scanned for secrets and linted. To have Claude review pull requests too, run
`claude setup-token`, then add the token as a repo secret (as one line, with no breaks):

```sh
gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo __OWNER__/__NAME__
```

## Uninstall

TODO: how to remove anything this installs. Deleting the folder is enough if it installs nothing.

## Credits

- TODO: projects, libraries or references this builds on.

## License

MIT, see [LICENSE](LICENSE).
