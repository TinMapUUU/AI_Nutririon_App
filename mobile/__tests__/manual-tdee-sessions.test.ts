/**
 * Manual Test: Frontend TDEE calculation with sessions change
 *
 * Bug: Khi đổi từ 3 buổi → 7 buổi, TDEE không đổi
 * Root cause: Frontend dùng legacy activity_multiplier thay vì MET calculation
 * Fix: Implement đúng công thức MET-based: TDEE = (BMR × 1.2) + EEE_daily
 */

import { estimateActivityTdee } from '../components/ui/ActivityHabitPicker';
import type { ActivityInfo } from '../types/api';

// Test data
const BMR = 1688.75;
const WEIGHT = 70; // kg

const baseActivity: ActivityInfo = {
  activity_type: ['walking'],
  sessions_per_week: 3,
  minutes_per_session: 60,
  workout_style: 'moderate',
  sub_activity: null,
};

console.log('='.repeat(60));
console.log('TEST: TDEE với sessions_per_week thay đổi');
console.log('='.repeat(60));

// Test Case 1: 3 buổi/tuần
const activity3Sessions = { ...baseActivity, sessions_per_week: 3 };
const tdee3 = estimateActivityTdee(BMR, WEIGHT, activity3Sessions);

console.log('\nCase 1: 3 buổi/tuần × 60 phút');
console.log('  Weekly minutes:', 3 * 60, 'phút');
console.log('  MET base (Walking):', 3.5);
console.log('  Intensity (moderate):', 1.0);
console.log('  MET final:', 3.5);
console.log('  Calories/session:', ((3.5 * 3.5 * 70 / 200) * 60).toFixed(1), 'kcal');
console.log('  EEE daily:', (((3.5 * 3.5 * 70 / 200) * 60) * 3 / 7).toFixed(1), 'kcal');
console.log('  TDEE:', tdee3.toFixed(1), 'kcal/day');

// Test Case 2: 7 buổi/tuần
const activity7Sessions = { ...baseActivity, sessions_per_week: 7 };
const tdee7 = estimateActivityTdee(BMR, WEIGHT, activity7Sessions);

console.log('\nCase 2: 7 buổi/tuần × 60 phút');
console.log('  Weekly minutes:', 7 * 60, 'phút');
console.log('  MET base (Walking):', 3.5);
console.log('  Intensity (moderate):', 1.0);
console.log('  MET final:', 3.5);
console.log('  Calories/session:', ((3.5 * 3.5 * 70 / 200) * 60).toFixed(1), 'kcal');
console.log('  EEE daily:', (((3.5 * 3.5 * 70 / 200) * 60) * 7 / 7).toFixed(1), 'kcal');
console.log('  TDEE:', tdee7.toFixed(1), 'kcal/day');

// Verify difference
const difference = tdee7 - tdee3;
console.log('\n' + '='.repeat(60));
console.log('RESULT:');
console.log('  TDEE @ 3 sessions:', tdee3.toFixed(1), 'kcal');
console.log('  TDEE @ 7 sessions:', tdee7.toFixed(1), 'kcal');
console.log('  Difference:', difference.toFixed(1), 'kcal');
console.log('  Expected difference:', (((3.5 * 3.5 * 70 / 200) * 60) * (7 - 3) / 7).toFixed(1), 'kcal');
console.log('='.repeat(60));

// Expected calculation:
// Calories/session = (3.5 × 3.5 × 70 / 200) × 60 = 257.25 kcal
//
// @ 3 sessions:
// EEE_daily = 257.25 × 3 / 7 = 110.21 kcal
// TDEE = (1688.75 × 1.2) + 110.21 = 2136.71 kcal
//
// @ 7 sessions:
// EEE_daily = 257.25 × 7 / 7 = 257.25 kcal
// TDEE = (1688.75 × 1.2) + 257.25 = 2283.75 kcal
//
// Difference = 2283.75 - 2136.71 = 147.04 kcal ✅

if (difference < 100) {
  console.log('\n❌ FAIL: TDEE should increase significantly when sessions increase!');
  console.log('Bug: Sessions change not affecting TDEE calculation');
} else {
  console.log('\n✅ PASS: TDEE correctly increases with more sessions');
}
