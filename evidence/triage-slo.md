# Jira triage timing

Recorded November 28, 2026 using PowerShell 7.7.0 and Apple’s on-device language model on macOS 27.2.1. Each pass used the same six English-language development fixtures and their expected decisions. Jira HTTP responses were simulated. The production PowerShell entry point and the local model ran on the Mac in plan mode.

| Fixture | Expected next step | Rules | Rules + AI | Longest AI-enabled run |
| --- | --- | --- | --- | ---: |
| EVAL-1 | Container role | Container role | Container role | 0.003 s |
| EVAL-2 | Group membership | Group membership | Group membership | 0.001 s |
| EVAL-3 | Container role | Human review | Container role | 2.627 s |
| EVAL-4 | Group membership | Human review | Human review | 0.851 s |
| EVAL-5 | Human review | Human review | Human review | 0.778 s |
| EVAL-6 | Human review | Human review | Human review | 0.001 s |

The clock starts before the Jira read and stops once the workflow selects a next step. Errors, wrong decisions and unnecessary referrals count as misses. EVAL-4 documents the role grant in prose, but the model produced insufficient supporting evidence to route it automatically.

Queue wait, engineer handling time and time to restore access were outside this replay. On live tickets, the output includes both the Jira creation time and decision time so support can also track the interval from ticket opening to its first triage decision using the earliest recorded run.

After building the helper with the README instructions, run the comparison in PowerShell with the following command.

```powershell
1..3 | ForEach-Object { ./evidence/Measure-Triage.ps1 } | Format-Table Ticket, Mode, Actual, Seconds, MetObjective
```
