# Điều tra lỗi quét YouTube và tải giá RevenueCat

> 2026-10-02 · Record: REVIEW · Scope: BUG-2026-030 YouTube URL extraction và BUG-2026-031 RevenueCat Android price/package mapping · Source: user screenshots, approved patch, live public URL probe, EAS metadata and complete automated suites; deploy/device UAT pending

## Kết luận

Hai lỗi độc lập đã được sửa trong worktree và chuyển sang `IN_PROGRESS`. Automated verification đã đạt; chưa deploy backend, chưa tạo AAB mới và chưa có user acceptance trên artifact mới nên không được ghi `FIXED`/`VERIFIED`.

- `BUG-2026-030`: backend nay hợp nhất metadata oEmbed/player/OG/Twitter. Playability lỗi theo egress chỉ được fallback khi watch page vẫn có title hoặc description công khai có nghĩa; thumbnail-only, generic title và video thật sự unavailable vẫn fail closed.
- `BUG-2026-031`: mobile và backend nay có default exact aliases cho ba Android IDs quan sát được; EAS production/preview cũng khai báo aliases. Unknown ID vẫn fail closed. Current Offering còn cần dashboard/runtime verification.

## Nguyên nhân và đường chạy

### YouTube

`POST /recipes/generate-from-url` gọi `fetch_url_content`. Với YouTube, backend tải canonical watch page, thử oEmbed, đọc `ytInitialPlayerResponse`, rồi trả `422` với `YOUTUBE_UNAVAILABLE_ERROR` khi `playabilityStatus` khác `OK` và không có `videoDetails`.

Đường chạy này gộp nhiều trạng thái của provider/egress vào cùng thông báo “video không khả dụng, riêng tư hoặc bị giới hạn”. Vì cùng code và URL thành công local, bằng chứng hiện tại không hỗ trợ kết luận video hỏng hoặc URL sai.

### RevenueCat

`Purchases.getOfferings()` trả Current Offering. `getRevenueCatPackageForProductId` chỉ nhận package nếu `resolvePremiumProductId(item.product.identifier)` trả một trong `premium_monthly`, `premium_annual`, `premium_lifetime`. Khi không map được package, `paywall.tsx` nhận `null`, không đọc `StoreProduct.priceString` và dùng copy “Không tải được giá”.

ID quan sát từ ảnh RevenueCat:

| Plan logic | Product identifier quan sát | Resolver trước patch |
| --- | --- | --- |
| `premium_monthly` | `mupy_premium:monthly` | `null` |
| `premium_annual` | `mupy_premium:annual` | `null` |
| `premium_lifetime` | `mupy_premium_lifetime` | `null` |

Ba kết quả `null` trên là bằng chứng trước patch. Sau patch, resolver mobile và backend đều map lần lượt về `premium_monthly`, `premium_annual`, `premium_lifetime`.

Remote EAS environment-name audit trước patch ngày 2026-10-02:

| Environment | RevenueCat variables nhìn thấy | Kết luận giới hạn |
| --- | --- | --- |
| `production` | `EXPO_PUBLIC_REVENUECAT_ANDROID_API_KEY` | Có Android key hiện tại; không có ba alias hoặc entitlement override |
| `preview` | Không có | Release APK preview không có key từ EAS environment |
| `development` | Không có | Local `.env` có Test Store key nhưng bị `.easignore` loại khỏi EAS archive |

## Evidence

- URL công khai: redirect/watch page HTTP `200`; HTML có `playabilityStatus=OK` và `videoDetails`.
- YouTube oEmbed cho URL trả `401`; parser vẫn có HTML fallback.
- Chạy trực tiếp `fetch_url_content` trên current source: có YouTube metadata, title và `source_reliability=high`.
- Trước patch không có focused YouTube parser/playability regression trong `backend/tests`; patch đã thêm regression riêng.
- Trước patch, chạy resolver với ba product identifier trong ảnh cho kết quả `null`; sau patch cả ba map đúng plan logic.
- ADB xác nhận app đang cài trên BlueStacks là `com.ainutrition.app` version `1.0.0`/`versionCode=14`, installer `com.android.vending`. EAS xác nhận Production build `14` dùng commit `a9093e9`, trùng current HEAD.
- RevenueCat React Native SDK là `10.4.3`, đủ mới cho Test Store hiện hành.

## Implementation and verification

- Backend YouTube: thêm page metadata extraction/merge và invariant `title hoặc description có nghĩa`; không cho thumbnail hoặc private/deleted/unavailable sentinel vượt gate. Bốn regression tests bao phủ degraded public metadata và các nhánh fail-closed.
- RevenueCat: thêm ba default aliases trong mobile/backend, explicit non-secret aliases trong EAS production/preview và `.env.example`, đồng thời mở rộng contract tests cho đúng identifiers trong screenshot.
- Backend URL/payment focused suite: 7/7 PASS. Full backend suite với Redis 7 tạm thời: 175/175 PASS.
- Mobile: `test:v1` 79/79 PASS; `subscription:check`, `typecheck`, `i18n:check`, `quota:check`, `ui:check`, `theme:check` đều PASS.
- Live post-patch probe của exact YouTube URL có metadata/title và `source_reliability=high`.
- `git diff --check` PASS. Ruff không có sẵn trong Python environment local; CI lint chưa được chạy trong phiên này.

## Required action và verification

1. Deploy backend chứa patch rồi chạy exact public URL và một private/deleted control; kiểm tra warning kỹ thuật nếu fallback xảy ra.
2. Trong RevenueCat dashboard, xác nhận Current Offering gắn đủ ba Android packages và Google Play base plans đang active cho tester.
3. Tạo Production AAB mới, cài từ Play test track, xác nhận ba `priceString`, purchase, restore, entitlement và backend sync. Test Store chỉ dùng development/debug build với Test Store key, không dùng release preview/production.

## Remaining risks

- Không có log/playability reason từ backend deploy nên subtype ban đầu của `BUG-2026-030` vẫn chưa xác định; fallback đã được giới hạn để không mở rộng trust boundary.
- Ảnh RevenueCat là Product Catalog, chưa chứng minh Current Offering đang gắn package nào; alias mismatch trong app đã sửa nhưng Offering vẫn cần dashboard verification.
- EAS variable audit phản ánh cấu hình hiện tại; production artifact `14` đã được fingerprint theo version/installer/commit nhưng metadata hiện có không cho biết thời điểm từng environment variable được tạo.

## Liên kết owner

- [Bug/Success](../04_QUALITY/BUGS.md)
- [Integrations](../02_ARCHITECTURE/INTEGRATIONS.md)
- [Frontend](../02_ARCHITECTURE/FRONTEND.md)
- [API flow](../02_ARCHITECTURE/API_FLOW.md)
- [Test matrix](../04_QUALITY/TEST_MATRIX.md)
