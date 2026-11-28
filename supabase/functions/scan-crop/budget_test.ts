import { Budget } from './budget.ts';

function assertEqual(actual: unknown, expected: unknown, label: string) {
  if (actual !== expected) {
    throw new Error(`${label}: expected ${expected}, got ${actual}`);
  }
}

Deno.test('a fresh budget has all its time left and is not exhausted', () => {
  const budget = new Budget(30_000, () => 0);

  assertEqual(budget.remainingMs(), 30_000, 'remaining');
  assertEqual(budget.exhausted, false, 'exhausted');
});

Deno.test('the budget is spent as time passes', () => {
  let now = 0;
  const budget = new Budget(30_000, () => now);
  now = 29_000;

  assertEqual(budget.remainingMs(), 1_000, 'remaining');
});

Deno.test('too little time left to finish an attempt counts as exhausted', () => {
  let now = 0;
  const budget = new Budget(30_000, () => now);
  now = 28_500;

  assertEqual(budget.exhausted, true, 'exhausted');
});

Deno.test('one attempt never gets more than its own limit', () => {
  const budget = new Budget(30_000, () => 0);

  assertEqual(budget.attemptMs(12_000), 12_000, 'attempt');
});

Deno.test('the last attempt gets only what is left', () => {
  let now = 0;
  const budget = new Budget(30_000, () => now);
  now = 20_000;

  assertEqual(budget.attemptMs(12_000), 10_000, 'attempt');
});
