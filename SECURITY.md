# Security Policy

## Scope

This is a collection of read-only diagnostic scripts for SQL Server, PostgreSQL, MySQL (SQL) and MongoDB (mongosh JavaScript), plus a runner (`bin/dmc-dba`) that executes them. The primary security concerns are:

1. **A script claims to be read-only but mutates state.**
2. **A script returns sensitive data unexpectedly** (e.g. plaintext from a column, credentials in cached or running query text, document contents from the MongoDB oplog). Runner reports store script output, so the same applies to them.
3. **A script behaves dangerously on a specific engine version or edition** (e.g. takes excessive locks, fills the plan cache, triggers an autogrow storm, loads a busy node).

If you find any of the above, please report it privately rather than opening a public issue.

## Reporting

- Open a **GitHub Security Advisory** on this repository: `Security` tab → `Report a vulnerability`.
- Or email the maintainers at the address listed on the DMC organisation page.

We aim to acknowledge reports within 5 business days and ship a fix or mitigation within 30 days for confirmed issues.

## Out of scope

- Vulnerabilities in the database engines themselves. Report those to the vendor: Microsoft for SQL Server, the PostgreSQL project, Oracle for MySQL, MongoDB Inc. for MongoDB.
- Misuse of a script that is correctly labelled (e.g. running a 🔴 Heavy script during peak load).
- Performance characteristics that match the documented impact rating.

## Disclosure

After a fix is released, we will publish a brief advisory in the repository's Security Advisories section, crediting the reporter unless they request otherwise.
