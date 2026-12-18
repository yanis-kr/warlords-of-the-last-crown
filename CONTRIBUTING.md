# Contributing

Start from an issue with acceptance criteria. Run `./tools/validate-fast.ps1` (web build, fixtures and the iPhone `@fast` browser tests, about 3 minutes) before submitting a focused pull request. That is the only required local validation; run `./tools/test.ps1` when you change engine rules and let CI run the full suites. Explain the change, evidence, and any unverified device checks. Do not commit generated builds or credentials.
