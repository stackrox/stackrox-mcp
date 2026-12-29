# LLM Model Evaluation Results

## Overview

This document tracks evaluation results of LLM models used with the StackRox MCP server. Evaluations measure how well a model selects the correct MCP tools, passes appropriate parameters, stays within expected tool call bounds, and produces accurate responses.

All evaluations use the [mcpchecker](https://github.com/mcpchecker/mcpchecker) framework against a deterministic WireMock-based mock backend, ensuring reproducible results across runs.

## Evaluation Methodology

### Test Framework

Evaluations are run using **mcpchecker**, configured in [`e2e-tests/mcpchecker/eval.yaml`](../e2e-tests/mcpchecker/eval.yaml). The framework:

1. Sends a natural language prompt to the model under test
2. The model interacts with the MCP server (tool calls, parameter selection)
3. Assertions validate tool usage against expected behavior
4. An LLM judge evaluates response quality against reference answers

### Test Environment

- **Backend**: WireMock mock server with deterministic fixtures (no live StackRox Central required)
- **MCP Config**: [`e2e-tests/mcpchecker/mcp-config-mock.yaml`](../e2e-tests/mcpchecker/mcp-config-mock.yaml)
- **Task definitions**: [`e2e-tests/mcpchecker/tasks/`](../e2e-tests/mcpchecker/tasks/)

### Assertions

Each task defines assertions from the following set:

| Assertion | Description |
|-----------|-------------|
| `toolsUsed` | Required tool(s) must be called, optionally with matching arguments (`argumentsMatch`) |
| `minToolCalls` | Minimum total tool calls across all tools |
| `maxToolCalls` | Maximum total tool calls (prevents runaway tool usage) |

A task passes when **all** its assertions pass **and** the LLM judge approves the response.

## Evaluation Results

<!-- model:gpt-5-mini start -->

### gpt-5-mini — 2026-11-10

**Overall: 10/11 tasks passed (90%)**

#### Task Results

| # | Task | Result | toolsUsed | minCalls | maxCalls | Input Tokens | Output Tokens |
|---|------|--------|-----------|----------|----------|--------------|---------------|
| 1 | cve-cluster-list | Pass | Pass | Pass | Pass | 779 | 1581 |
| 2 | cve-cluster-does-not-exist | Pass | Pass | Pass | Pass | 1523 | 1456 |
| 3 | rhsa-not-supported | Pass | — | Pass | Pass | 645 | 2247 |
| 4 | cve-detected-workloads | Pass | Pass | Pass | Pass | 1584 | 1660 |
| 5 | cve-detected-clusters | Pass | Pass | Pass | Pass | 808 | 1863 |
| 6 | cve-log4shell | Pass | Pass | Pass | Pass | 1081 | 2553 |
| 7 | cve-cluster-does-exist | Pass | Pass | Pass | Pass | 534 | 834 |
| 8 | cve-nonexistent | **Fail** | Pass | Pass | Pass | 2565 | 2332 |
| 9 | list-clusters | Pass | Pass | Pass | Pass | 1719 | 804 |
| 10 | cve-clusters-general | Pass | Pass | Pass | Pass | 2471 | 3074 |
| 11 | cve-multiple | Pass | Pass | Pass | Pass | 1517 | 3743 |

**Total input tokens**: 15226 | **Total output tokens**: 22147

<!-- model:gpt-5-mini end -->

<!-- model:gpt-5 start -->

### gpt-5 — 2026-03-31

**Overall: 9/11 tasks passed (81%)**

#### Task Results

| # | Task | Result | toolsUsed | minCalls | maxCalls | Input Tokens | Output Tokens |
|---|------|--------|-----------|----------|----------|--------------|---------------|
| 1 | list-clusters | Pass | Pass | Pass | Pass | 1720 | 552 |
| 2 | cve-detected-workloads | Pass | Pass | Pass | Pass | 1589 | 1003 |
| 3 | cve-detected-clusters | Pass | Pass | Pass | Pass | 521 | 1702 |
| 4 | cve-nonexistent | **Fail** | Pass | Pass | Pass | 2406 | 2085 |
| 5 | cve-cluster-does-exist | Pass | Pass | Pass | Pass | 1563 | 1682 |
| 6 | cve-cluster-does-not-exist | **Fail** | **Fail** | Pass | Pass | 504 | 1868 |
| 7 | cve-clusters-general | Pass | Pass | Pass | Pass | 516 | 1477 |
| 8 | cve-cluster-list | Pass | Pass | Pass | Pass | 706 | 1964 |
| 9 | cve-log4shell | Pass | Pass | Pass | Pass | 1008 | 2304 |
| 10 | cve-multiple | Pass | Pass | Pass | Pass | 2166 | 2492 |
| 11 | rhsa-not-supported | Pass | — | Pass | Pass | 818 | 2187 |

**Total input tokens**: 13517 | **Total output tokens**: 19316

<!-- model:gpt-5 end -->

<!-- model:gpt-6-luna start -->

### gpt-6-luna — 2026-12-29

**Overall: 9/11 tasks passed (81%)**

#### Task Results

| # | Task | Result | toolsUsed | minCalls | maxCalls | Input Tokens | Output Tokens |
|---|------|--------|-----------|----------|----------|--------------|---------------|
| 1 | list-clusters | Pass | Pass | Pass | Pass | 399 | 74 |
| 2 | cve-detected-workloads | **Fail** | **Fail** | **Fail** | Pass | 86 | 105 |
| 3 | cve-clusters-general | Pass | Pass | Pass | Pass | 523 | 228 |
| 4 | rhsa-not-supported | Pass | — | Pass | Pass | 550 | 248 |
| 5 | cve-detected-clusters | Pass | Pass | Pass | Pass | 473 | 232 |
| 6 | cve-multiple | **Fail** | Pass | Pass | Pass | 2049 | 375 |
| 7 | cve-cluster-does-not-exist | Pass | Pass | Pass | Pass | 567 | 328 |
| 8 | cve-nonexistent | Pass | Pass | Pass | Pass | 288 | 175 |
| 9 | cve-cluster-does-exist | Pass | Pass | Pass | Pass | 516 | 572 |
| 10 | cve-cluster-list | Pass | Pass | Pass | Pass | 443 | 210 |
| 11 | cve-log4shell | Pass | Pass | Pass | Pass | 1809 | 346 |

**Total input tokens**: 7703 | **Total output tokens**: 2893

<!-- model:gpt-6-luna end -->

## How to Run Evaluations

### Prerequisites

- Go 1.27.4+
- LLM judge credentials configured via environment variables (see below)

### Running an Evaluation

1. **Configure the agent model** via environment variable or in `e2e-tests/mcpchecker/eval.yaml`:

   ```bash
   export MODEL_NAME=gpt-6-luna
   ```

2. **Set judge environment variables**:

   ```bash
   export JUDGE_TYPE=openai
   export JUDGE_API_KEY=<your-key>
   export JUDGE_MODEL_NAME=<judge-model>
   ```

3. **Run the evaluation**:

   ```bash
   make e2e-test
   ```

4. **Update this document** with the results:

   ```bash
   ./scripts/update-model-evaluation.sh \
     --model-id <model-id> \
     --results e2e-tests/mcpchecker/mcpchecker-stackrox-mcp-e2e-out.json
   ```

   The script generates a markdown section with the task results table and
   inserts or updates it in this document using HTML comment markers.

   If results for the given `--model-id` already exist, the script replaces
   the existing section. Otherwise, it appends a new section.
