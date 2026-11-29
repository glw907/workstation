# Planning a system

Every spec screens its choices by "The screen". A new system also gets the two readers of "Two readers apart". A
new system is a spec that starts a repo, adds a service or a package that others build on, or replaces a working
part. The steps exist because an agent builds on a choice, and copies it, before anyone names it. No method finds
every choice, so a task session that meets one later still records it (`SKILL.md` "In place of a question").

## The screen

In the brainstorm, Geoff names the requirement that carries the most value or risk. The author lists the spec's
choices of three sorts: those it makes openly, those it makes without saying so, and those it leaves for the first
code to settle. Each gets Zimmermann's seven tests, as the screen brief gives them, at one to two minutes a choice
(<https://ozimmer.ch/practices/2020/09/24/ASRTestECSADecisions.html>). A choice that meets one test passes and
becomes a proposed record (`writing-a-spec.md`).

A shape that every package repeats meets the fifth test. An id's type, where a setting is declared, and what an
error looks like are shapes of that kind. Its record is written in the first task, before a second package copies
it, and where a tool can hold the shape, a gate check holds it (`repo-files.md` "Rules a tool can check").
Dubplate settled each such shape once per package and paid for the cleanup later.

The spec gives each record one line, and a new system's spec gives each screened-out candidate one line. The
records sit in the spec's research file, in the form `repo-files.md` "Decision records" gives.

## Two readers apart

Before the fresh reader of `writing-a-spec.md` "Before approval", two more readers on the review model read the
draft, one with each brief below. Neither sees the other's answer, because the risks only one reader names are
the ones a single reader misses (Brown, <https://riskstorming.com/>). Copy the draft into an empty scratch folder
and put its path in place of `<design file>`. The author looks hardest at what only one reader named.

At most 10 choices pass. When more do, the 10 costliest to undo stay, and the rest are listed as screened out.
When the readers disagree on a choice, its record carries both views.

Each brief asks where the design is heavier than its purpose needs. Geoff sees both of those paragraphs beside
what the author cut, because a reviewer adds layers as readily as a builder.

## The screen brief

```text
You are reading a design document for a piece of software before its code is written. Your job is to list the choices in it that would be expensive to reverse once code is built on them.

Read exactly one file and nothing else: <design file>

Do not open any other file on disk, do not search the disk, do not use the web, and do not look at any git repository. Everything you need is in that file. The test depends on you knowing only what that document says. At the end of your answer, list every file you opened.

Context you may use: the code will be written by AI coding agents. Agents write code quickly, copy whatever pattern is already in the repository, and add code more readily than they remove it.

Method. List candidate choices of three sorts: choices the document makes openly, choices it makes without saying so, and choices it leaves unmade that the first code would settle by default. They may be about structure, quality goals such as speed or security, dependencies, interfaces, or construction techniques (language, tools, conventions).

Screen each candidate with these seven tests, spending no more than a minute or two on each candidate. A candidate is significant if it meets one or more:
1. It is tied to high business value or business risk.
2. It is a concern of a particularly important stakeholder.
3. It asks for a runtime quality well beyond what the existing system already gives.
4. It brings an outside dependency whose behavior may be unpredictable, unreliable, or outside the project's control.
5. It cuts across many parts of the system and their interactions.
6. It is the first of its kind for this project or team.
7. Something like it has caused trouble, overruns, or dissatisfaction on a similar earlier project.

Output, as plain markdown, at most 800 words:

A. At most 10 choices that passed the screen, ranked by what reversing would cost, most costly first. For each one give: the choice in one sentence; whether the document states it, implies it, or leaves it unmade; the numbers of the tests it meets; the plainest conventional option (what common practice or the existing system would do by default) and whether the document's pick departs from it; what holding the choice costs while the work goes on; what reversing it would cost after six months of building; and what cheap evidence, gathered before committing, would show the pick works.

B. Candidates you screened out, one line each with the reason.

C. One short paragraph on where the design is more complicated or more unusual than its stated purpose needs.

D. The files you opened.

Be specific and concrete. Do not pad, and do not soften a finding.
```

## The pre-mortem brief

```text
You are reading a design document for a piece of software before its code is written. Your job is a pre-mortem: imagine the project failed in a costly way, and work back to the early choices most likely to have caused it.

Read exactly one file and nothing else: <design file>

Do not open any other file on disk, do not search the disk, do not use the web, and do not look at any git repository. Everything you need is in that file. The test depends on you knowing only what that document says. At the end of your answer, list every file you opened.

Context you may use: the code will be written by AI coding agents. Agents write code quickly, copy whatever pattern is already in the repository, and add code more readily than they remove it.

The scenario. It is a year after this document was written, and the project failed in a costly way. Nobody was careless; each step looked reasonable when it was taken.

Output, as plain markdown, at most 700 words:

A. The 5 most likely stories of what went wrong, most likely first. For each one give: the early choice that caused it, in one sentence; whether the document states that choice, implies it, or leaves it unmade; why it looked right at the time, in the document's terms; what made it expensive later; the plainest conventional option that was available instead; and the cheapest check, done before any code, that would have exposed the problem.

B. One short paragraph on where the design is more complicated or more unusual than its stated purpose needs.

C. The files you opened.

Be specific and concrete. Rank honestly: if one story is far more likely than the rest, say so. Do not pad, and do not soften a finding.
```
