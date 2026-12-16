'use strict';

const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { OPT_IN_MARKER, evaluateIssue, renderEpicComment, apiConfig, main } = require('../scripts/github/dependency-readiness.cjs');

function issue(overrides = {}) {
  return {
    number: 189,
    title: 'Guided tutorial integration',
    state: 'OPEN',
    body: `${OPT_IN_MARKER}`,
    labels: { nodes: [] },
    assignees: { nodes: [] },
    blockedBy: { nodes: [] },
    ...overrides,
  };
}

test('completed dependency blocks work and removes stale readiness label', () => {
  const result = evaluateIssue(issue({
    labels: { nodes: [{ name: 'agent-ready' }, { name: 'agent:1' }] },
    blockedBy: { nodes: [{ number: 20, state: 'OPEN' }] },
  }));
  assert.equal(result.status, 'blocked');
  assert.deepEqual(result.addLabels, ['blocked']);
  assert.deepEqual(result.removeLabels, ['agent-ready']);
});

test('closed dependencies make an unassigned issue eligible', () => {
  const result = evaluateIssue(issue({
    labels: { nodes: [{ name: 'blocked' }, { name: 'agent-ready' }] },
    blockedBy: { nodes: [{ number: 20, state: 'CLOSED' }] },
  }));
  assert.equal(result.status, 'ready');
  assert.deepEqual(result.addLabels, []);
  assert.deepEqual(result.removeLabels, ['blocked']);
});

test('independently eligible opted-in issue receives agent-ready once', () => {
  const first = evaluateIssue(issue());
  assert.equal(first.status, 'ready');
  assert.deepEqual(first.addLabels, ['agent-ready']);
  const rerun = evaluateIssue(issue({ labels: { nodes: [{ name: 'agent-ready' }] } }));
  assert.equal(rerun.status, 'ready');
  assert.deepEqual(rerun.addLabels, []);
  assert.deepEqual(rerun.removeLabels, []);
});

test('manual blocked gate without a native dependency is preserved', () => {
  const result = evaluateIssue(issue({ labels: { nodes: [{ name: 'blocked' }] } }));
  assert.equal(result.status, 'manual-blocked');
  assert.deepEqual(result.addLabels, []);
  assert.deepEqual(result.removeLabels, []);
});

test('assignment and in-progress status are never changed', () => {
  const assigned = evaluateIssue(issue({
    labels: { nodes: [{ name: 'blocked' }, { name: 'agent:1' }] },
    assignees: { nodes: [{ login: 'owner' }] },
    blockedBy: { nodes: [{ number: 20, state: 'CLOSED' }] },
  }));
  const active = evaluateIssue(issue({
    labels: { nodes: [{ name: 'in-progress' }] },
    blockedBy: { nodes: [{ number: 20, state: 'OPEN' }] },
  }));
  assert.equal(assigned.status, 'owned');
  assert.equal(active.status, 'owned');
  assert.deepEqual(assigned.addLabels, []);
  assert.deepEqual(assigned.removeLabels, []);
  assert.deepEqual(active.addLabels, []);
  assert.deepEqual(active.removeLabels, []);
});

test('closed and non-opted-in issues are not modified', () => {
  const completed = evaluateIssue(issue({ state: 'CLOSED', labels: { nodes: [{ name: 'blocked' }] } }));
  const unmanaged = evaluateIssue(issue({ body: 'No automation marker.' }));
  assert.equal(completed.status, 'completed');
  assert.equal(unmanaged.status, 'unmanaged');
  assert.deepEqual(completed.addLabels, []);
  assert.deepEqual(completed.removeLabels, []);
  assert.deepEqual(unmanaged.addLabels, []);
  assert.deepEqual(unmanaged.removeLabels, []);
});

test('deferred multiplayer issue #149 remains outside automation', () => {
  const multiplayer = evaluateIssue(issue({
    number: 149,
    body: 'Multiplayer remains deferred.',
    labels: { nodes: [{ name: 'blocked' }] },
  }));
  assert.equal(multiplayer.status, 'unmanaged');
  assert.deepEqual(multiplayer.addLabels, []);
  assert.deepEqual(multiplayer.removeLabels, []);
});

test('write-enabled workflow waits for successful main validation and has no PR trigger', () => {
  const workflow = fs.readFileSync(path.resolve(__dirname, '../.github/workflows/dependency-readiness.yml'), 'utf8');
  assert.match(workflow, /workflow_run:/);
  assert.match(workflow, /conclusion == 'success'/);
  assert.match(workflow, /head_branch == 'main'/);
  assert.match(workflow, /workflow_dispatch:/);
  assert.match(workflow, /issues: write/);
  assert.doesNotMatch(workflow, /^\s+pull_request:/m);
});

test('epic summary is stable, sorted and reports native progress and blockers', () => {
  const epic = {
    number: 361,
    title: 'Reports',
    subIssuesSummary: { completed: 1, total: 4 },
    subIssues: { nodes: [
      { number: 189, title: 'Tutorial', state: 'OPEN', labels: { nodes: [{ name: 'blocked' }] }, assignees: { nodes: [] }, blockedBy: { nodes: [{ number: 293, state: 'OPEN' }, { number: 296, state: 'CLOSED' }] } },
      { number: 298, title: 'Campaign', state: 'OPEN', labels: { nodes: [{ name: 'agent:1' }] }, assignees: { nodes: [{ login: 'yanis-kr' }] }, blockedBy: { nodes: [{ number: 359, state: 'OPEN' }] } },
      { number: 290, title: 'Completed', state: 'CLOSED', labels: { nodes: [] }, assignees: { nodes: [] }, blockedBy: { nodes: [] } },
      { number: 300, title: 'Untracked', state: 'OPEN', labels: { nodes: [] }, assignees: { nodes: [] }, blockedBy: { nodes: [] } },
    ] },
  };
  const children = [
    { issue: issue({ number: 298, title: 'Campaign', assignees: { nodes: [{ login: 'yanis-kr' }] } }), status: 'owned', openDependencies: [{ number: 359 }] },
    { issue: issue({ number: 189, title: 'Tutorial' }), status: 'blocked', openDependencies: [{ number: 293 }, { number: 296 }] },
  ];
  const body = renderEpicComment(epic, children, 'https://github.com/owner/repo/actions/runs/123');
  assert.match(body, /1\/4 complete/);
  assert.ok(body.indexOf('#189') < body.indexOf('#298'));
  assert.match(body, /#189 Tutorial: \*\*blocked\*\*; waiting on #293/);
  assert.match(body, /#290 Completed: \*\*completed\*\*/);
  assert.match(body, /#300 Untracked: \*\*untracked-open\*\*/);
  assert.equal((body.match(/^- #/gm) || []).length, 4);
  assert.match(body, /owned by @yanis-kr/);
  assert.equal(body, renderEpicComment(epic, children, 'https://github.com/owner/repo/actions/runs/123'));
});

test('API configuration requires a repository and token', () => {
  assert.throws(() => apiConfig({ GITHUB_TOKEN: 't' }), /GITHUB_REPOSITORY/);
  assert.throws(() => apiConfig({ GITHUB_REPOSITORY: 'o/r' }), /GITHUB_TOKEN/);
  assert.deepEqual(apiConfig({ GITHUB_REPOSITORY: 'o/r', GITHUB_TOKEN: 't' }), {
    owner: 'o', name: 'r', token: 't', apiUrl: 'https://api.github.com',
    serverUrl: 'https://github.com', runId: 'local',
  });
});

test('rerunning unchanged input does not repeat label or epic-comment writes', async () => {
  const labels = [];
  const comments = [];
  const requests = [];
  const currentIssue = () => issue({
    labels: { nodes: labels.map((name) => ({ name })) },
    blockedBy: { nodes: [{ number: 293, title: 'Transfers', state: 'OPEN' }] },
    parent: {
      number: 361,
      title: 'Reports',
      state: 'OPEN',
      subIssuesSummary: { completed: 0, total: 7 },
    },
  });
  const fetchStub = async (url, init = {}) => {
    requests.push({ url, method: init.method || 'GET', body: init.body ? JSON.parse(init.body) : null });
    if (url.endsWith('/graphql')) {
      const query = JSON.parse(init.body).query;
      if (query.includes('issue(number:$number)')) {
        return {
          ok: true,
          status: 200,
          json: async () => ({
            data: {
              repository: {
                issue: {
                  number: 361,
                  title: 'Reports',
                  state: 'OPEN',
                  url: 'https://github.com/owner/repository/issues/361',
                  subIssuesSummary: { completed: 0, total: 1 },
                  subIssues: { pageInfo: { hasNextPage: false, endCursor: null }, nodes: [currentIssue()] },
                },
              },
            },
          }),
        };
      }
      return {
        ok: true,
        status: 200,
        json: async () => ({
          data: {
            repository: {
              issues: {
                pageInfo: { hasNextPage: false, endCursor: null },
                nodes: [currentIssue()],
              },
            },
          },
        }),
      };
    }
    if (url.includes('/comments?')) {
      return { ok: true, status: 200, json: async () => comments };
    }
    if (url.endsWith('/issues/189/labels')) {
      labels.push(...JSON.parse(init.body).labels);
      return { ok: true, status: 200, json: async () => [] };
    }
    if (url.endsWith('/issues/361/comments')) {
      const comment = { id: 500, body: JSON.parse(init.body).body };
      comments.push(comment);
      return { ok: true, status: 201, json: async () => comment };
    }
    throw new Error(`Unexpected request: ${init.method || 'GET'} ${url}`);
  };
  const env = {
    GITHUB_REPOSITORY: 'owner/repository',
    GITHUB_TOKEN: 'token',
    GITHUB_RUN_ID: '123',
  };

  await main(env, fetchStub);
  assert.deepEqual(labels, ['blocked']);
  assert.equal(comments.length, 1);
  const isIssueWrite = (request) => ['POST', 'PATCH', 'DELETE'].includes(request.method) && !request.url.endsWith('/graphql');
  const writesAfterFirstRun = requests.filter(isIssueWrite).length;

  await main(env, fetchStub);
  const writesAfterSecondRun = requests.filter(isIssueWrite).length;
  assert.equal(comments.length, 1);
  assert.equal(writesAfterSecondRun, writesAfterFirstRun, JSON.stringify(requests));
});
