# Security pass (lens 3)

Work through the attack surface rather than file by file, using the exposure map from setup. Every candidate still goes through Refute in SKILL.md.

## Contents
- Stack CVEs
- Dependencies and supply chain
- Auth map
- Input handling
- Secrets and crypto
- Logging and privacy
- LLM features
- Platform checklists
- Verifying security findings

## Stack CVEs

For every layer in the stack map, look up the current advisories with web search or fetch: each project's own security or release pages (php.net, nodejs.org security releases, python.org, the Kotlin and JetBrains security pages, Gradle advisories, the monthly Android Security Bulletin, …), plus OSV, NVD and GitHub advisories. Many advisories only apply in certain configurations, so check each one's conditions against the repo's config (php.ini, PHP-FPM pools, nginx or Apache config, session settings, enabled extensions) and say whether this program is exposed or just running an affected version. Then:
- pinned to a vulnerable version (`FROM php:8.4.27-fpm` after 8.4.28 fixed it) → a finding, with the first fixed version
- floating tag (`php:8.4-fpm`, `node:22-alpine`) → the fix is a fresh pull, rebuild and redeploy, outside the code: it goes in the final summary
- a version that only exists on a server, not in the repo → a question ("what does `php -v` say on the server?")
- an end-of-life runtime branch → a finding, since it won't get the next fix either
- an OS-level advisory (Android Security Bulletin, kernel) → a finding only if the app uses the affected component (WebView, media codecs, …) or its minimum OS level lets it run on devices that will never get the fix; otherwise one line in the summary
- no web access → the report says the runtime CVE check was skipped and why

## Dependencies and supply chain

- known CVEs from the baseline audit
- unmaintained, archived or abandoned packages; a critical package with a single maintainer
- unpinned versions, a missing or uncommitted lockfile
- names one letter off a popular package; private package names that also resolve on a public registry
- code that runs at install or build time: npm `preinstall`/`postinstall`, Gradle plugins from unusual repositories, `curl | sh` in Dockerfiles, CI or setup scripts

## Auth map

List every route, handler, command and job, who may call each, and where that is enforced. The usual finds: routes with no check, checks done only in the frontend or app, IDs taken from the request with no ownership check (IDOR), and code that runs before authentication but didn't need to.

## Input handling

Every place untrusted input reaches a query, a shell, a file path, a template, a redirect, an outbound URL (SSRF), a deserializer (`unserialize`, `pickle`, YAML loaders, Java serialization) or a regex (ReDoS).

## Secrets and crypto

Hardcoded keys, secrets in git history (from the baseline scan), weak password hashing (md5, sha1, unsalted), predictable tokens (`Math.random`, `rand()`, plain `random` used for security), TLS verification turned off, hardcoded IVs or salts, an algorithm chosen by untrusted input (JWT `alg`). A found secret needs rotating: record where it is, never its value.

## Logging and privacy

Passwords, tokens or personal data in logs, crash reports or analytics. Personal data kept longer, or sent further, than the feature needs.

## LLM features

If the code calls a language model:
- untrusted content (web pages, emails, user uploads, issue text) reaching a prompt that can trigger tools or actions: prompt injection
- model output used as code, SQL, shell or HTML without checks
- secrets or other users' data placed in prompts
- no cap on tokens, requests or cost per user

## Platform checklists

- Android or Kotlin: [android.md](android.md)
- web apps, APIs, nginx, Docker, compose and CI: [web-and-deploy.md](web-and-deploy.md)
- other mobile platforms: the OWASP MASVS; other web stacks: the OWASP ASVS or Top 10

## Verifying security findings

Only with a local run or a scratch test, never against a deployed or remote host, and never with public exploit code. For a code-level finding, the scratch test sends the malicious input and shows it getting through. For a runtime CVE, "confirmed" means the pinned version is in the affected range and the config meets the advisory's conditions.
