---
name: report-writing
description: Use when writing or editing a report, findings page, experiment write-up, summary for leadership, Notion page, shared design or research notes, or shareable Markdown doc for this user, including moving local notes into Notion. Covers voice, tense, evidence, audience level, page structure, and what org-wide pages must leave out. Apply together with pstack:unslop.
---

# Report writing

How this user wants written findings: Notion pages, Markdown summaries, experiment write-ups and
leadership updates. Run the pstack:unslop rules as well. The rules below add to them.

## Voice

- No first-person or second-person words: no "we", "our", "us", "I", "you". Write impersonally.
  - "a test we ran" becomes "a test run for this evaluation"
  - "We want a small service we can host" becomes "The goal is a small, self-hosted service"
  - "When we reversed the list" becomes "With the list reversed"
  - "Our guess is" becomes "One possible cause is"
  - "I found no sign" becomes "There is no sign"
  - "you can only switch it off" becomes "it can only be switched off"
  - Headings too: "What we tested" becomes "What was tested"
- Third-person "it" and "its" for a system or component are fine.

## Register

- Professional and technical, never conversational. No details of how the work happened that do
  not matter to the reader: no "laptop", "my machine", city or country names, "spun up".
  - "a request took 2.3 s from the laptop" becomes "end-to-end time at a remote test client"
  - "two trips from home to the server" becomes "two sequential HTTP calls that crossed regions"
- Name the mechanism precisely: endpoint names, parameters and metric names in code formatting,
  and the source of each number ("server metrics", "client timing").
- Rule out alternatives with evidence when it matters: "Server load was not a factor. The server
  shows at most one running request in every 10-second interval."
- A suspected cause is a hypothesis: "One possible cause is ... This is not confirmed in the
  source."
- Leave out names the user asked to omit, such as a vendor or platform, and use one generic term
  for it everywhere on the page, including headings and tables.
- A colon never joins two full sentences. Use a period. A colon only introduces a list.
- One hedge per claim. If a sentence says "estimate", drop "roughly" or "about" next to it.

## Sentences

Writing takes effort. Draft every sentence, then reread it as the reader would. Rules alone do
not make prose readable.

- Don't repeat the subject's name in back-to-back sentences. Use a pronoun, merge the sentences,
  or start from another subject.
  - "The service caches results. Results never leave the service. The service clears them hourly."
    becomes "The service caches results and clears them hourly. Results never leave it."
- Every pronoun and possessive needs one clear antecedent. "Lets apps sign a user in with their
  account" (the apps' or the user's?) becomes "lets apps sign a user in with the user's account".
- Every sentence names its actor. No subjectless imperatives in a list of rows that otherwise
  name one, and no inanimate things doing what a system or person does.
  - "Validate the input" in a list of "The server MUST..." rows becomes "The server MUST validate
    the input"
  - "An error renders a page" becomes "When a request fails, the server shows a page"
- Name the specific thing, not a category. "A specific format" becomes the format's name.
  "Activity" becomes the list of events it stands for.
- Keep "either ... or" and list items parallel. "Must be either local or use TLS" becomes "Must
  either be local or use TLS".
- Join a citation with a clause, not a trailing comma. "..., RFC 1234." becomes "..., as RFC 1234
  requires."
- When a rule or behavior exists for a reason, give the reason in the same place.
- No sentence fragments that start with "Or" or "And".
- Check facts while rewriting. A rewrite that makes a claim more specific must still match the
  source.

## Time

- No test dates and no relative time: no "today", "tomorrow", "so far", "for now", "currently
  unmeasured", "N days old", "Tests run X to Y", "Research notes from <date>".
- Replace relative time with the fact: "the library is 10 days old" becomes "the library is new,
  so there is little outside experience running it in production". "The service today" becomes
  "the current service".
- Dates that are facts about the subject may stay, such as a release date or "version 2.0 has
  not shipped".
- When a later result settles an open item, rewrite the item with the result. Do not leave
  "still unmeasured" next to a measured number.

## Evidence

- Every claim needs a number or a named test behind it. Say which test.
- Never write a result the data does not support. If a test was not finished, say it was not
  finished and why. Do not report its outcome.
- Mark estimates as estimates and keep them separate from measurements. Arithmetic on measured
  numbers, such as items per hour, counts as an estimate.
- Unverified research claims get a short qualifier: "could not be confirmed", "unverified".

## Audience level

- Leadership docs use plain business language. No internal IDs, list positions, counts of
  internal units, flags, image names or internal field names. Say what the result means:
  - Not: "records 0 and 2 of the result set matched the wrong schema field"
  - Instead: "It labeled a list of regions as stock levels. Wrong"
- Describe failures by what went wrong for the reader, not by mechanism names. "Picks whatever
  appears first in the list" beats "position bias".
- Engineering detail pages may keep exact IDs, settings and numbers. Link to them from the
  summary instead of repeating the detail.
- Cost lines state the billing basis, such as "billed by the hour, however many requests it handles".

## Structure

- One topic per section. A speed table holds speed only. Accuracy goes in the results section,
  not as an extra column elsewhere.
- Overview page for an experiment: what it is about, a link to the summary, an answers table
  (question, answer, where the evidence is), what was tested, what was not tested, links to
  detail pages.
- Summary page for leadership: short version, results, why the losing option fails, speed,
  cost, about the subject, limits, next steps, links to details.
- Detail pages hold method, setup, raw numbers and where the raw data lives.
- An overview page also carries a short "Where it stands" status list and an "Observations"
  section with one subsection per finding. Lead each subsection with a sentence-case heading that
  states the finding ("The cache only warms up with varied requests"), then the measurement,
  then the consequence or fix. Latency findings use a table of components with value and source.
- When new results land, update every section they touch: status, answers table, what was
  tested, what was not tested. A stale "not tested" line next to a new result is a defect.
- No sections about the writer's method, such as "How the count works", "Judgment calls" or
  "Methodology", unless the user asks for one. Put a caveat in the row or sentence it qualifies,
  such as a Status cell that reads "Met, with one exception" followed by the exception.
- Every cell matches its column header. A Format column holds formats, not who issued something.
- When the user says "deslop" or "unslop" about a page, run a prose pass with these rules and
  pstack:unslop, and report the specific fixes. Writing a page with the rules in mind is not a
  pass. Fetch the live page and check every sentence and table cell, including table rows.
- Keep the user's own edits. If the user deleted a line or section, do not put it back. Read the
  current version before every edit.

## Shared notes pages

Notion pages are shared org-wide. Notes on a piece of work, such as design notes, research and
prototype findings, read as findings and decisions, not as a personal log or an engineering log.

- Content is technical facts, design, decisions and open technical questions only.
- No personal or project-politics context: who asked for the work, what a person cares about or
  wants, side-project framing, sales or pitch framing, "ask <name>", "needs <name>'s input".
  - "<name> gave this as a side project" and "<name> cares about the method, not a demo" are cut.
  - "Sharper question for <name>: was it removed because nothing used it?" becomes the neutral
    open question "Was it removed because nothing used it, or because the design was wrong?"
- Name a person only when they are part of a fact, and only by name: "<name> refactored the
  module", never "<name> (the architect)" or "the architect".
- No opinions about people or products that are not technical findings. "The UI serves neither
  audience well" and "feels clunky" are cut or restated neutrally.
- No to-do content: no checkboxes, "Next steps", parking lots, "Done when", working rules for an
  agent. Describe a planned phase by what it delivers ("This phase records who requested each
  change"). State untested items as untested ("The research did not test pagination").
- No AI-process history: no "assistant thread", "agent session", "the AI thought", tables of
  assistant corrections. Keep only the resulting design statement and its reason.
- No repo-level detail in running text: no branch names, commit IDs, file:line references, code
  symbols cited as evidence, CLI commands, workspace or job IDs, local paths nobody else can open
  (`~/Downloads/...`). State the finding the detail supported: "the feature was removed in
  February 2025", not the commit hash. Step-by-step setup guides keep their command
  blocks, and API reference tables keep their endpoint paths.
- A page that converts a conversation or local notes keeps every finding, number and date that is
  a fact about the subject.

### Hierarchy and existing pages

- Before writing, search the workspace for pages that already cover the topic.
- Put new pages under the page the user names, grouped into section pages by topic, with one page
  per source note. Section pages hold a one-paragraph scope and mentions of related existing pages.
- Where content already exists elsewhere in Notion, replace it with one sentence and a mention of
  that page. Keep only what the existing page lacks.
- Link related pages with Notion mentions, not file names.
- Edit only the pages created for the task and the parent page the user named. Read other pages,
  never change them.
- No decorative emoji icons on pages or callouts.
