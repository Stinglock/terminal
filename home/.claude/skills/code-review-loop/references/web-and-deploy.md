# Web, deployment and CI checklist

Load during lenses 1 and 3 for a web app, an API, or anything with nginx, Docker, compose or CI config. The OWASP ASVS is the wider frame; these are the usual finds.

## Contents
- Sessions and HTTP
- Reverse proxy (nginx and similar)
- Docker and compose
- CI workflows

## Sessions and HTTP

- cookie flags: `HttpOnly`, `Secure`, `SameSite`
- CSRF protection on state-changing requests
- CORS: wildcard origins, credentials allowed with a reflected origin
- security headers (CSP, `X-Content-Type-Options`, frame protection, HSTS where served over HTTPS)
- rate limiting on login, sign-up, password reset and expensive endpoints
- error pages or debug modes that leak stack traces, versions or paths
- open redirects in login and `next=` parameters

## Reverse proxy (nginx and similar)

- the auth gate runs before every protected location, including static files and API paths, and a new location can't slip past it
- client IP taken from `X-Forwarded-For` or similar only when the request came from a trusted proxy
- responses for signed-in users marked uncacheable (`Cache-Control: private, no-store`), so neither the proxy nor a CDN serves one user's data to another
- `server_tokens off`, sensible `client_max_body_size`, timeouts
- directory listing, `.git`, `.env` or backup files reachable from the web root

## Docker and compose

- containers running as root, or with extra capabilities, `privileged`, or the docker socket mounted
- ports published on all interfaces when only localhost needs them (`127.0.0.1:port:port`)
- no memory limit on a shared host
- default credentials, debug mode, secrets baked into the image or passed as build args
- `.env` files readable by more than their owner

## CI workflows

- third-party actions not pinned to a commit SHA
- secrets exposed to pull requests from forks; `pull_request_target` or `workflow_run` checking out untrusted code
- `${{ github.event.* }}` text (titles, bodies, branch names) placed straight into a `run:` script
- AI coding agents in CI whose prompt, or the files they read, can contain text from issues, PRs or comments by outsiders, with write tokens or secrets in reach
- broader `permissions:` than the job needs
