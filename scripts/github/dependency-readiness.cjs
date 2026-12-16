#!/usr/bin/env node
'use strict';

const OPT_IN_MARKER = '<!-- dependency-readiness:auto -->';
const BLOCKED_LABEL = 'blocked';
const READY_LABEL = 'agent-ready';
const ACTIVE_LABEL = 'in-progress';

function evaluateIssue(issue) {
  const labels = new Set((issue.labels?.nodes || []).map((label) => label.name));
  const dependencies = issue.blockedBy?.nodes || [];
  const openDependencies = dependencies.filter((dependency) => dependency.state !== 'CLOSED');
  const result = {
    issueNumber: issue.number,
    status: 'unmanaged',
    addLabels: [],
    removeLabels: [],
    dependencies,
    openDependencies,
  };

  if (issue.state !== 'OPEN') {
    result.status = 'completed';
    return result;
  }
  if (!issue.body?.includes(OPT_IN_MARKER)) return result;

  if ((issue.assignees?.nodes || []).length > 0 || labels.has(ACTIVE_LABEL)) {
    result.status = 'owned';
    return result;
  }

  if (openDependencies.length > 0) {
    result.status = 'blocked';
    if (!labels.has(BLOCKED_LABEL)) result.addLabels.push(BLOCKED_LABEL);
    if (labels.has(READY_LABEL)) result.removeLabels.push(READY_LABEL);
    return result;
  }

  // An opted-in issue with no dependency edges and a blocked label has a
  // manual gate. Leave that gate intact; only dependency edges can clear it.
  if (dependencies.length === 0 && labels.has(BLOCKED_LABEL)) {
    result.status = 'manual-blocked';
    return result;
  }

  result.status = 'ready';
  if (labels.has(BLOCKED_LABEL)) result.removeLabels.push(BLOCKED_LABEL);
  if (!labels.has(READY_LABEL)) result.addLabels.push(READY_LABEL);
  return result;
}

function renderEpicComment(epic, evaluations, runUrl) {
  const progress = epic.subIssuesSummary || {};
  const completed = Number.isFinite(progress.completed) ? progress.completed : '?';
  const total = Number.isFinite(progress.total) ? progress.total : '?';
  const lines = [
    `<!-- dependency-readiness:epic:${epic.number} -->`,
    '## Dependency readiness snapshot',
    `Native sub-issue progress: **${completed}/${total} complete**.`,
    '',
    'Direct child status:',
  ];

  const evaluatedByNumber = new Map(evaluations.map((evaluation) => [evaluation.issue.number, evaluation]));
  const children = epic.subIssues?.nodes || [];
  for (const issue of [...children].sort((a, b) => a.number - b.number)) {
    const evaluation = evaluatedByNumber.get(issue.number);
    const labels = new Set((issue.labels?.nodes || []).map((label) => label.name));
    const assignees = issue.assignees?.nodes || [];
    let status;
    if (issue.state === 'CLOSED') status = 'completed';
    else if (evaluation) status = evaluation.status;
    else if (assignees.length > 0) status = 'owned';
    else if (labels.has(ACTIVE_LABEL)) status = 'in progress';
    else if (labels.has(BLOCKED_LABEL)) status = 'manual-blocked';
    else if (labels.has(READY_LABEL)) status = 'agent-ready';
    else status = 'untracked-open';

    const openDependencies = (issue.blockedBy?.nodes || []).filter((dependency) => dependency.state !== 'CLOSED');
    const dependencyText = openDependencies.length
      ? `; waiting on ${openDependencies.map((item) => `#${item.number}`).join(', ')}`
      : '';
    const owners = assignees.map((person) => `@${person.login}`).join(', ');
    const ownerText = owners ? `; owned by ${owners}` : '';
    lines.push(`- #${issue.number} ${issue.title}: **${status}**${dependencyText}${ownerText}`);
  }

  lines.push('', `Last evaluated by [workflow run](${runUrl}).`);
  return lines.join('\n');
}

function apiConfig(env = process.env) {
  const repository = env.GITHUB_REPOSITORY || '';
  const [owner, name] = repository.split('/');
  if (!owner || !name) throw new Error('GITHUB_REPOSITORY must be owner/repository');
  if (!env.GITHUB_TOKEN) throw new Error('GITHUB_TOKEN is required');
  return {
    owner,
    name,
    token: env.GITHUB_TOKEN,
    apiUrl: (env.GITHUB_API_URL || 'https://api.github.com').replace(/\/$/, ''),
    serverUrl: (env.GITHUB_SERVER_URL || 'https://github.com').replace(/\/$/, ''),
    runId: env.GITHUB_RUN_ID || 'local',
  };
}

async function main(env = process.env, fetchImpl = globalThis.fetch) {
  const config = apiConfig(env);
  const runUrl = `${config.serverUrl}/${config.owner}/${config.name}/actions/runs/${config.runId}`;
  const headers = {
    Authorization: `Bearer ${config.token}`,
    Accept: 'application/vnd.github+json',
    'X-GitHub-Api-Version': '2022-11-28',
    'Content-Type': 'application/json',
  };

  async function request(url, init = {}) {
    const response = await fetchImpl(url, { ...init, headers: { ...headers, ...(init.headers || {}) } });
    if (!response.ok) {
      const detail = await response.text();
      throw new Error(`GitHub API ${response.status} for ${url}: ${detail}`);
    }
    return response.status === 204 ? null : response.json();
  }

  const query = `query($owner:String!, $name:String!, $cursor:String) {
    repository(owner:$owner, name:$name) {
      issues(first:100, states:OPEN, after:$cursor) {
        pageInfo { hasNextPage endCursor }
        nodes {
          number title state body url
          labels(first:100) { nodes { name } }
          assignees(first:20) { nodes { login } }
          blockedBy(first:100) { nodes { number title state url } }
          parent { number title state url subIssuesSummary { completed total } }
        }
      }
    }
  }`;

  const epicQuery = `query($owner:String!, $name:String!, $number:Int!, $cursor:String) {
    repository(owner:$owner, name:$name) {
      issue(number:$number) {
        number title state url subIssuesSummary { completed total }
        subIssues(first:100, after:$cursor) {
          pageInfo { hasNextPage endCursor }
          nodes {
            number title state body url
            labels(first:100) { nodes { name } }
            assignees(first:20) { nodes { login } }
            blockedBy(first:100) { nodes { number title state url } }
          }
        }
      }
    }
  }`;

  const issues = [];
  let cursor = null;
  do {
    const result = await request(`${config.apiUrl}/graphql`, {
      method: 'POST',
      body: JSON.stringify({ query, variables: { owner: config.owner, name: config.name, cursor } }),
    });
    if (result.errors?.length) throw new Error(`GitHub GraphQL error: ${JSON.stringify(result.errors)}`);
    const page = result.data.repository.issues;
    issues.push(...page.nodes);
    cursor = page.pageInfo.hasNextPage ? page.pageInfo.endCursor : null;
  } while (cursor);

  const evaluations = [];
  for (const issue of issues) {
    if (!issue.body?.includes(OPT_IN_MARKER)) continue;
    const evaluation = evaluateIssue(issue);
    if (evaluation.status !== 'unmanaged') evaluations.push({ issue, ...evaluation });

    for (const label of evaluation.removeLabels) {
      await request(`${config.apiUrl}/repos/${config.owner}/${config.name}/issues/${issue.number}/labels/${encodeURIComponent(label)}`, {
        method: 'DELETE',
      });
      console.log(`#${issue.number}: removed ${label}`);
    }
    if (evaluation.addLabels.length) {
      await request(`${config.apiUrl}/repos/${config.owner}/${config.name}/issues/${issue.number}/labels`, {
        method: 'POST',
        body: JSON.stringify({ labels: evaluation.addLabels }),
      });
      console.log(`#${issue.number}: added ${evaluation.addLabels.join(', ')}`);
    }
  }

  const epics = new Map();
  for (const evaluation of evaluations) {
    const parent = evaluation.issue.parent;
    if (!parent || parent.state !== 'OPEN') continue;
    if (!epics.has(parent.number)) epics.set(parent.number, { parent, evaluations: [] });
    epics.get(parent.number).evaluations.push(evaluation);
  }

  for (const { parent, evaluations: children } of epics.values()) {
    let cursor = null;
    let epic = null;
    do {
      const result = await request(`${config.apiUrl}/graphql`, {
        method: 'POST',
        body: JSON.stringify({ query: epicQuery, variables: { owner: config.owner, name: config.name, number: parent.number, cursor } }),
      });
      if (result.errors?.length) throw new Error(`GitHub GraphQL error: ${JSON.stringify(result.errors)}`);
      const page = result.data.repository.issue;
      if (!page) throw new Error(`Parent issue #${parent.number} was not found`);
      if (!epic) epic = { ...page, subIssues: { nodes: [] } };
      epic.subIssues.nodes.push(...page.subIssues.nodes);
      cursor = page.subIssues.pageInfo.hasNextPage ? page.subIssues.pageInfo.endCursor : null;
    } while (cursor);

    const commentBody = renderEpicComment(epic, children, runUrl);
    let page = 1;
    let existing = null;
    while (!existing) {
      const comments = await request(`${config.apiUrl}/repos/${config.owner}/${config.name}/issues/${parent.number}/comments?per_page=100&page=${page}`);
      existing = comments.find((comment) => comment.body?.includes(`<!-- dependency-readiness:epic:${parent.number} -->`)) || null;
      if (existing || comments.length < 100) break;
      page += 1;
    }

    if (existing?.body !== commentBody) {
      if (existing) {
        await request(`${config.apiUrl}/repos/${config.owner}/${config.name}/issues/comments/${existing.id}`, {
          method: 'PATCH',
          body: JSON.stringify({ body: commentBody }),
        });
        console.log(`#${parent.number}: updated dependency summary`);
      } else {
        await request(`${config.apiUrl}/repos/${config.owner}/${config.name}/issues/${parent.number}/comments`, {
          method: 'POST',
          body: JSON.stringify({ body: commentBody }),
        });
        console.log(`#${parent.number}: created dependency summary`);
      }
    } else {
      console.log(`#${parent.number}: dependency summary unchanged`);
    }
  }

  console.log(`Evaluated ${evaluations.length} opted-in open issue(s) across ${epics.size} open epic(s).`);
}

if (require.main === module) {
  main().catch((error) => {
    console.error(error.stack || error);
    process.exitCode = 1;
  });
}

module.exports = { OPT_IN_MARKER, evaluateIssue, renderEpicComment, apiConfig, main };
