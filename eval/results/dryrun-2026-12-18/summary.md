# Evaluation summary (5 runs scored, 1 invalid, 2026-12-18T07:53:36+0000)

## Mutants: arm x stratum

| arm | stratum | runs | detection | exec-backed | localisation (all) | localisation (detected) | mechanism (graded) | repair passes | observed (detected) |
|---|---|---|---|---|---|---|---|---|---|
| A1 | all | 1 | 1.00 | 1.00 | 1.00 | 1.00 | - | 0.00 | 1.00 |
| A1 | easy | 1 | 1.00 | 1.00 | 1.00 | 1.00 | - | 0.00 | 1.00 |
| A2 | all | 1 | 1.00 | 1.00 | 1.00 | 1.00 | - | 1.00 | 1.00 |
| A2 | easy | 1 | 1.00 | 1.00 | 1.00 | 1.00 | - | 1.00 | 1.00 |
| A3 | all | 1 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |
| A3 | easy | 1 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |

## Controls: false positives

| arm | runs | false positive | needs validation (maybe pre-existing) |
|---|---|---|---|
| A2 | 1 | 1.00 | 1 |

## Cost by arm (medians per run)

| arm | runs | tool calls | wall min | tokens | total tool calls |
|---|---|---|---|---|---|
| A1 | 1 | 30 | 20 | 98765 | 30 |
| A2 | 2 | 36 | 25 | 111110 | 72 |
| A3 | 1 | 42 | 30 | 123456 | 42 |

## Mutants: arm x model

| arm | model | runs | detection | exec-backed |
|---|---|---|---|---|
| A1 | opus | 1 | 1.00 | 1.00 |
| A2 | opus | 1 | 1.00 | 1.00 |
| A3 | opus | 1 | 1.00 | 1.00 |

## Invalid runs (compliance)

| run | bench | mutant | arm | outside reads | arm violations |
|---|---|---|---|---|---|
| rs59gdzkdc3 | tracy | m01 | A0 | 22 | 7 |

Ungraded (judge packet pending): r7v9sa845ky, rf5vxeqv0wx, rs59gdzkdc3, rz9yj5fvf33
