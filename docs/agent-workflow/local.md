# Run the agent workflow on your machine

The same flow as in the cloud, from issue to pull request, but started and approved in your terminal.
The agents, models and tool limits are the same as in the [cloud workflow](README.md).

Use it for work you want to steer or try out. Use the cloud for work that should run while you are away.

```mermaid
flowchart TD
    type([You type an issue,<br/>or give its number]) --> triage[triage]
    triage --> plan[architect writes the plan]
    plan --> approve{{You approve in the chat}}
    approve -- "change it" --> plan
    approve -- yes --> implement[implementer,<br/>in its own worktree]
    implement --> check[Formatting, unit tests,<br/>integration tests]
    check --> review[Three reviewers]
    review -- "real findings" --> implement
    review --> pr([Pull request])
    pr --> cloud[GitHub takes over:<br/>CI, review, CI fixes]
```

## What you need

- [Claude Code](https://code.claude.com/docs), signed in.
- [GitHub CLI](https://cli.github.com) signed in (`gh auth login`), with push access to this repository.
- JDK 25, Maven 3.9+, Node.js, Git. On Windows, Git Bash (comes with Git for Windows).
- If JDK 25 is not your default, set it in `.claude/settings.local.json`, which Git ignores:

  ```json
  { "env": { "JAVA_HOME": "C:\\Users\\you\\.jdks\\jdk-25" } }
  ```
- Optional: Docker, for the Kafka and Elasticsearch integration tests. Without it they run only in CI on the PR.

## Use it

Open Claude Code in the repository and type the issue:

```text
/work-issue Look up one employee by id in spring-testing.
Add GET /api/employees/{id}. A known id returns the employee, an unknown id returns 404.
```

or take one that exists on GitHub: `/work-issue 80`.

Then:

1. Answer questions, if triage or the architect has any.
2. Read the plan and approve it, or say what to change. **Your approval also covers pushing the branch
   and opening the PR.**
3. Wait. You can keep working: the agents use their own folder, not your checkout.
4. Review and merge the PR on GitHub, as in the cloud flow.

`/work-issue` without text lists the work in progress. You can close the session and continue later.

## Without a chat

The skill only runs a script, which you can also use directly (in Git Bash on Windows):

```bash
w=.claude/skills/work-issue/work-issue.sh
bash $w start 80          # or: bash $w start - < issue.md   (first line is the title)
bash $w triage issue-80
bash $w plan issue-80     # read the plan; change it with: echo "..." | bash $w note issue-80
bash $w implement issue-80
bash $w check issue-80
bash $w review issue-80
bash $w pr issue-80       # the first step that changes anything on GitHub
bash $w clean issue-80    # after the merge
```

`start` prints the id to use. For a typed issue it looks like `local-look-up-one-employee-by-id-in`.

## Where things are

| What | Where |
|---|---|
| Working folder of an issue | `../<repository>-worktrees/<id>` |
| Branch | `agent/<id>`, on GitHub only after `pr` |
| Plan, results, agent logs | `.agent/` in the working folder |

## Differences from the cloud

| | Cloud | Local |
|---|---|---|
| Start | `agent:triage` label | `/work-issue` |
| Plan and approval | Issue comment, `/approve` | In the chat |
| Typed issue | Is a GitHub issue | Stays on your machine; its text goes into the PR |
| Review | On the PR | Before the PR, and again on the PR |
| Commits | `github-actions[bot]` | Your Git identity |
| What limits the agents | Tool limits, and a token that cannot push | Tool limits only |

**About the last row:** the agents cannot run `git push` or change anything on GitHub with `gh`, and changes to `.github/` or
`.claude/` are refused. They can read only the working folder. But Maven runs the code an agent wrote, with your
user account and your GitHub login. In the cloud that happens on a throwaway machine. So only approve plans you have read,
and do not paste text from people you do not trust. `start` accepts only GitHub issues that you wrote,
and the agents get only your own comments. If another person's issue or comment matters, describe it in
your own words.

## Do not run both on one issue

An `agent:*` label starts the cloud agents, and the issue templates set one. `start` refuses such an
issue. To work on an issue locally, create it without a template, or just type it.
