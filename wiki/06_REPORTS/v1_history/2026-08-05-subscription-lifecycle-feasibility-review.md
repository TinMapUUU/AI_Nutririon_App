# Subscription lifecycle feasibility review

> 2026-08-05 · Record: REVIEW · Scope: payment subscription UX, repurchase guard, renewal, cancellation and expiration warning · Source: owner-provided RevenueCat Test Store observations, current mobile source and executed local checks

## Kết luận

Quyết định `IMPLEMENT_MVP_MITIGATION_FIRST` khả thi và đã được triển khai trong mobile. MVP không hỗ trợ switch-plan khi Premium còn hiệu lực: UI không còn hiển thị “Chuyển sang gói này”, purchase action bị khóa và store từ chối trước khi gọi RevenueCat.

Implementation đạt `AUTOMATED_TESTED` bằng local contract/type/i18n checks. Không có Development Build, store runtime hoặc user acceptance mới, vì vậy PAY-01 không được đóng.

## Trạng thái đã quan sát

- **Owner-provided runtime evidence:** giao dịch Premium lần đầu trên RevenueCat Test Store kích hoạt entitlement và backend sync thành công.
- **Owner-provided runtime evidence:** khi user đang có gói X chọn gói Y, Test Store báo purchase thành công nhưng gói active vẫn là X; không có evidence X đã chuyển sang Y hoặc Y đang chờ kích hoạt.
- **Code-confirmed:** paywall trước mitigation hiển thị `paywall.switchPlan` cho gói khác và store chỉ chặn khi mua lại đúng current product.

## Quyết định MVP

| Subscription state | Purchase action | UX sau mitigation |
| --- | --- | --- |
| Chưa có Premium, state đã verified | Cho phép | Hiển thị các gói và CTA purchase |
| Premium active, sẽ gia hạn | Khóa | Hiển thị gói hiện tại, ngày gia hạn và `Quản lý gói` |
| Premium active, không gia hạn | Khóa đến ngày hết hạn | Hiển thị ngày hết hạn và cảnh báo auto-renew đã tắt |
| Premium Lifetime | Khóa toàn bộ | Hiển thị Premium trọn đời, không hiển thị cảnh báo hết hạn |
| Premium đã hết hạn, state đã verified | Cho phép | Mở lại package selection và purchase |
| State chưa đồng bộ/không xác định | Khóa tạm thời | Hiển thị “Đang xác minh gói” và retry |

Nguyên tắc an toàn là fail closed: không xác định được subscription state thì không tạo giao dịch mới.

## Implementation mapping

- `mobile/lib/subscriptionPurchasePolicy.ts` chuẩn hóa state `active`/`eligible`/`unknown` dùng chung cho store, Paywall và Profile.
- `mobile/stores/subscriptionStore.ts` chặn `active`/`unknown` state và re-check active entitlement ngay trước `purchaseRevenueCatPackage`.
- `mobile/app/paywall.tsx` khóa package selection cho active/unknown state; active Premium chuyển sang `Quản lý gói`; unknown state có retry; recurring/Lifetime lifecycle copy dùng `willRenew` và `expirationDate`.
- `mobile/app/(tabs)/profile.tsx` không cho web checkout bypass active/unknown guard; chuyển về paywall để hiển thị safe state.
- `mobile/locales/{vi,en}/payments.json`, `mobile/lib/i18n.ts` và `mobile/scripts/check-i18n.js` đồng bộ copy/key.
- `mobile/scripts/check-subscription-contract.mjs` bảo vệ guard ordering và cấm `paywall.switchPlan`.

## Evidence

| Check | Result | Evidence level |
| --- | --- | --- |
| `npm.cmd run typecheck` | PASS | `AUTOMATED_TESTED` |
| `npm.cmd run i18n:check` | PASS | `AUTOMATED_TESTED` |
| `npm.cmd run subscription:check` | PASS | `AUTOMATED_TESTED` |
| `npm.cmd run ui:check` | PASS | `AUTOMATED_TESTED` |

Không có backend API/schema, Docker, quota policy hoặc RevenueCat configuration change.

## Remaining verification

- Development Build cần xác nhận active Monthly/Annual/Lifetime không mở purchase sheet cho gói khác.
- Xác nhận `Quản lý gói` mở store management; cancel auto-renew cập nhật `willRenew=false` và đúng expiration copy.
- Xác nhận sau expiration và successful refresh, package selection/purchase được mở lại.
- Re-run purchase lần đầu và restore trong Development Build/production-like environment.

PAY-01 remains blocked at the runtime verification boundary and is not `FIXED` or `VERIFIED` by this mitigation.

## Liên kết owner

- [Frontend](../../02_ARCHITECTURE/FRONTEND.md)
- [User flows](../../03_WORKFLOWS/USER_FLOWS.md)
- [Module workflows](../../03_WORKFLOWS/MODULE_WORKFLOWS.md)
- [Test matrix](../../04_QUALITY/TEST_MATRIX.md)
- [Decision](../../05_DECISIONS/DECISIONS.md#dec-2026-002)
- [Release status](../../01_PROJECT/RELEASE_STATUS.md)
