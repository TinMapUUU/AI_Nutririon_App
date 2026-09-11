# Activity MET Flow Update · 2026-09-07

> 2026-09-07 · Record: AUDIT_FIX · Scope: TDEE/BMR/MET intensity multipliers, Pickleball, activity calculation consistency · Source: audit 2026-09-07, backend tests và manual verification

## Summary

**Audit TDEE/BMR/Exercise calculation đã hoàn thành.** Phát hiện và fix 3 critical bugs:

1. ✅ **Intensity multipliers không thống nhất** giữa legacy flow (`calorie_calculator.py`) và activity MET flow (`activity_calculator.py`)
2. ✅ **Pickleball thiếu ở frontend** UI và locales
3. ✅ **Config thiếu `AI_SCAN_TIMEOUT_SECONDS`** khiến AI MET fallback fail

**Test results:** 6/6 backend tests PASSED. Manual calculation verification PASSED.

---

## A. Root Causes

### 1. Intensity Multipliers Mismatch

**Backend có HAI bộ multipliers:**

✅ `activity_calculator.py:41` (Activity MET flow - ĐÚNG):
```python
INTENSITY_MULTIPLIERS = {"light": 0.75, "moderate": 1.0, "hard": 1.3, "intense": 1.6}
```

❌ `calorie_calculator.py:26-31` (Legacy flow - SAI):
```python
INTENSITY_FACTORS = {
    "light": 0.85,    # ❌ phải là 0.75
    "moderate": 1.0,  # ✅
    "hard": 1.1,      # ❌ phải là 1.3
    "intense": 1.2,   # ❌ phải là 1.6
}
```

❌ Frontend `ActivityHabitPicker.tsx:369-374` (SAI):
```typescript
const intensityFactor = {
    light: 0.85,    // ❌ phải là 0.75
    moderate: 1.0,  // ✅
    hard: 1.1,      // ❌ phải là 1.3
    intense: 1.2,   // ❌ phải là 1.6
}
```

**Requirement mapping:**
- "Sảng khoái" → 0.75
- "Hơi mệt" → 1.00
- "Khá mệt" → 1.30
- "Rất mệt" → 1.60

**Impact:**
- Legacy profile TDEE calculation dùng multipliers sai
- Frontend preview TDEE calculation dùng multipliers sai
- Activity MET flow `/activity/calculate` dùng multipliers đúng

### 2. Pickleball Missing in Frontend

**Backend:** ✅ `activity_calculator.py:29` có `"pickleball": 4.5`

**Frontend:** ❌ `ActivityPicker.tsx` không có Pickleball trong TEAM_SPORT_OPTIONS

**Impact:** User không thể chọn Pickleball từ UI, chỉ có thể nhập qua "Other" activity

### 3. Missing Config Field

**Issue:** `activity_calculator.py:77` dùng `settings.AI_SCAN_TIMEOUT_SECONDS` nhưng `config.py` không có field này

**Impact:** Test `test_custom_activity_uses_validated_ai_met_and_engine` fail với AttributeError

---

## B. Changes Made

### Backend Files

#### `backend/app/services/calorie_calculator.py`
Fixed intensity multipliers từ (0.85, 1.0, 1.1, 1.2) → (0.75, 1.0, 1.3, 1.6)

#### `backend/app/core/config.py`
Added missing field:
```python
AI_SCAN_TIMEOUT_SECONDS: float = 15.0
```

---

### Frontend Files

#### `mobile/components/ui/ActivityHabitPicker.tsx`
Fixed intensity multipliers từ (0.85, 1.0, 1.1, 1.2) → (0.75, 1.0, 1.3, 1.6)

#### `mobile/components/ui/ActivityPicker.tsx`
Added Pickleball to TEAM_SPORT_OPTIONS:
```typescript
{ labelKey: "activityPicker.subActivities.sports.pickleball", value: "sports:pickleball" },
```

#### `mobile/locales/vi/profile.json`
Added: `"pickleball": "Pickleball"`

#### `mobile/locales/en/profile.json`
Added: `"pickleball": "Pickleball"`

---

## C. Updated MET Catalog

Backend `activity_calculator.py:10-40` - **ALL CORRECT** ✅

| Activity | Base MET | VI | EN |
|---|---:|---|---|
| Đi bộ | 3.5 | Đi bộ | Walking |
| Chạy bộ | 8.0 | Chạy bộ | Running |
| Gym/Tạ | 4.5 | Gym / Nâng tạ | Gym / Weight training |
| Đạp xe | 5.5 | Đạp xe | Cycling |
| Bơi | 6.0 | Bơi | Swimming |
| Yoga/Pilates | 3.0 | Yoga / Pilates | Yoga / Pilates |
| Bóng đá | 7.0 | Bóng đá | Football |
| Bóng rổ | 6.5 | Bóng rổ | Basketball |
| Cầu lông | 5.5 | Cầu lông | Badminton |
| **Pickleball** | **4.5** | **Pickleball** | **Pickleball** |
| Bóng chuyền | 4.0 | Bóng chuyền | Volleyball |
| Bóng bàn | 4.0 | Bóng bàn | Table tennis |
| Boxing | 8.0 | Quyền Anh | Boxing |
| Muay Thai | 8.0 | Muay Thai | Muay Thai |
| Judo | 7.5 | Judo | Judo |
| Taekwondo | 7.5 | Taekwondo | Taekwondo |
| BJJ | 7.5 | Jiu-jitsu | Jiu-jitsu |
| Calisthenics | 5.0 | Tập tại nhà | Home workout |
| HIIT | 5.0 | - | - |

---

## D. Updated Intensity Table

**Unified across backend and frontend** ✅

| Intensity | Multiplier | VI Label | EN Label |
|---|---:|---|---|
| light | 0.75 | Sảng khoái, tươi tỉnh | Fresh and comfortable |
| moderate | 1.00 | Hơi mệt nhưng ổn | A bit tired but fine |
| hard | 1.30 | Khá mệt, cần nghỉ ngơi | Quite tired, need recovery |
| intense | 1.60 | Rất mệt, kiệt sức | Very tired, exhausted |

---

## E. Calculation Formulas

### BMR (Mifflin-St Jeor)

**Male:**
```
BMR = (10 × weight_kg) + (6.25 × height_cm) - (5 × age) + 5
```

**Female:**
```
BMR = (10 × weight_kg) + (6.25 × height_cm) - (5 × age) - 161
```

**Example - Male 70kg/175cm/22:**
```
BMR = (10×70) + (6.25×175) - (5×22) + 5
    = 700 + 1093.75 - 110 + 5
    = 1688.75 kcal/day
```

---

### TDEE with Activity

**Formula:**
```
TDEE = (BMR × 1.2) + EEE_daily

Where:
  MET_final = MET_base × intensity_multiplier
  
  Calories_per_session = (MET_final × 3.5 × weight_kg / 200) × minutes_per_session
  
  EEE_daily = (Calories_per_session × sessions_per_week) / 7
```

**Example - Walking (moderate, 3×60min/week, 70kg):**
```
MET_base = 3.5
Intensity = moderate (1.0)
MET_final = 3.5 × 1.0 = 3.5

Calories_per_session = (3.5 × 3.5 × 70 / 200) × 60
                     = 4.2875 × 60
                     = 257.2 kcal

EEE_daily = 257.2 × 3 / 7
          = 110.2 kcal/day

TDEE = (1688.75 × 1.2) + 110.2
     = 2026.5 + 110.2
     = 2136.7 kcal/day
```

---

### Sedentary (No Exercise)

**Special case:**
```
EEE_daily = 0
TDEE = BMR × 1.2
```

**UI behavior:**
- Sessions/week: disabled
- Minutes/session: disabled
- Intensity: disabled

---

## F. Test Results

### Backend Tests ✅

```bash
tests/test_activity_flows.py::test_no_exercise_sets_zero_eee_and_bmr_based_tdee PASSED
tests/test_activity_flows.py::test_custom_activity_uses_local_lookup_without_ai PASSED
tests/test_activity_flows.py::test_custom_activity_uses_validated_ai_met_and_engine PASSED
tests/test_activity_flows.py::test_ai_met_rejects_out_of_range_payload PASSED
tests/test_activity_flows.py::test_activity_request_accepts_zero_sessions_for_no_exercise PASSED
tests/test_activity_flows.py::test_pickleball_is_available_in_the_local_met_catalog PASSED

======================== 6 passed, 2 warnings in 1.57s ========================
```

### Manual Calculation Verification ✅

| Test Case | Status |
|---|---|
| BMR Male (70kg/175cm/22) | ✅ 1688.75 kcal |
| BMR Female (60kg/165cm/22) | ✅ 1360.25 kcal |
| TDEE No Exercise | ✅ BMR × 1.2 |
| TDEE Walking (moderate) | ✅ 2136.8 kcal |
| TDEE Pickleball (hard) | ✅ 1971.1 kcal |
| Intensity Multipliers | ✅ 0.75, 1.0, 1.3, 1.6 |

---

## G. Architecture Notes

### Single Source of Truth

**Backend `activity_calculator.py` là calculation engine chính:**
- MET catalog: dictionary với VI/EN keys
- Intensity multipliers: 0.75, 1.0, 1.3, 1.6
- Calculation logic: `calculate_activity_tdee()`
- AI fallback: `resolve_activity_met()`

**Frontend chỉ làm preview estimate:**
- `calculatePreviewBmr()`: client-side BMR estimate
- `estimateActivityTdee()`: client-side TDEE preview
- Có thể sai lệch nhỏ, không critical
- Backend API là authoritative

### Two TDEE Flows

**1. Activity MET Flow** (✅ ĐÚNG - dùng cho activity calculator):
- Endpoint: `POST /activity/calculate`
- Engine: `calculate_activity_tdee()`
- Input: MET_base, intensity, sessions, minutes
- Output: met_final, calories_session, eeedaily, tdee

**2. Legacy Profile Flow** (⚠️ đã fix intensity, nhưng vẫn dùng activity_level multiplier):
- Function: `calculate_weight_goal()`
- Engine: `calculate_tdee()` → `calculate_activity_multiplier()`
- Input: activity_level hoặc sessions/minutes
- Output: BMR, TDEE, calorie goal, macros

**Note:** Profile snapshot vẫn dùng legacy flow. Cần business approval để migrate sang MET engine.

---

## H. Remaining Issues

### Out of Scope (Không fix trong audit này)

1. **Legacy Profile TDEE Flow**
   - Vẫn dùng `calculate_tdee` thay vì MET engine
   - Đã fix intensity multipliers
   - Nhưng logic khác với activity MET flow
   - **Recommendation:** Business approval để migrate

2. **Scientific MET Provenance**
   - MET values hiện là product-defined
   - Chưa có metadata (source, source_year, source_reference)
   - **Recommendation:** Thêm metadata tracking cho compliance

3. **"Khác" Activity UI/UX**
   - "Khác" có sub-activity "other" nhưng không có custom input field rõ ràng
   - AI fallback hoạt động nhưng UX chưa tối ưu
   - **Status:** Functional, có thể improve UX

---

## I. Files Changed

```
backend/app/services/calorie_calculator.py          # Fixed intensity 0.75, 1.0, 1.3, 1.6
backend/app/core/config.py                          # Added AI_SCAN_TIMEOUT_SECONDS
mobile/components/ui/ActivityHabitPicker.tsx        # Fixed intensity 0.75, 1.0, 1.3, 1.6
mobile/components/ui/ActivityPicker.tsx             # Added Pickleball option
mobile/locales/vi/profile.json                      # Added Pickleball translation
mobile/locales/en/profile.json                      # Added Pickleball translation
```

**Total:** 6 files modified

---

## J. Migration từ 2026-09-04

**Previous audit (2026-09-04)** đã:
- Unify intensity factors lần đầu
- Implement activity MET flow
- Add Pickleball to backend

**This audit (2026-09-07)** discovered:
- Intensity unification CHƯA HOÀN THÀNH
- `calorie_calculator.py` vẫn dùng values cũ
- Frontend `ActivityHabitPicker.tsx` vẫn dùng values cũ
- Pickleball missing ở frontend UI

**Current status:** ✅ ALL FIXED

---

**Audit completed:** 2026-09-07  
**Status:** ✅ VERIFIED - All tests PASSED  
**Next action:** Update wiki index và module workflows
