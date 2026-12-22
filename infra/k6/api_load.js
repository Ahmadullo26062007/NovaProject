// NOVA API load test (stage 20). Run against STAGING only, with a dedicated test user's token:
//   k6 run -e BASE_URL=https://staging-api.example/api/v1 -e TOKEN=<test token> infra/k6/api_load.js
// Staging must raise NOVA_RATE_LIMIT_API for the test user, otherwise 429s dominate (by design).
import http from 'k6/http';
import { check, group, sleep } from 'k6';

const BASE = __ENV.BASE_URL || 'http://127.0.0.1:8000/api/v1';
const HEADERS = { Authorization: `Bearer ${__ENV.TOKEN}`, Accept: 'application/json', 'Accept-Language': 'uz' };

export const options = {
  scenarios: {
    mobile_users: {
      executor: 'ramping-vus',
      startVUs: 0,
      stages: [
        { duration: '1m', target: 50 },
        { duration: '3m', target: 50 },
        { duration: '1m', target: 0 },
      ],
    },
  },
  thresholds: {
    http_req_failed: ['rate<0.01'],
    'http_req_duration{name:dashboard}': ['p(95)<500'],
    'http_req_duration{name:transactions}': ['p(95)<300'],
    'http_req_duration{name:sync}': ['p(95)<400'],
  },
};

function get(path, name) {
  const r = http.get(`${BASE}${path}`, { headers: HEADERS, tags: { name } });
  check(r, { [`${name} 200`]: (res) => res.status === 200, [`${name} envelope`]: (res) => res.json('success') === true });
  return r;
}

export default function () {
  // App open: dashboard + background sync pull.
  group('open app', () => {
    get('/dashboard', 'dashboard');
    get('/sync/changes', 'sync');
  });
  sleep(2);
  group('browse', () => {
    get('/transactions?per_page=30', 'transactions');
    get('/tasks?filter[date]=today', 'tasks');
    get('/habits', 'habits');
  });
  sleep(3);
}
