> 2026-10-05 · Status: PENDING_USER_TEST · Scope: Account Premium quota 300/60 vẫn khóa feature và recipe links không được nhận diện · Source: user clarification, code trace, mobile regression và backend URL/payment tests

# Điều tra lỗi quét YouTube và tải giá RevenueCat

> 2026-10-02 · Record: REVIEW · Scope: BUG-2026-030 YouTube URL extraction và BUG-2026-031 RevenueCat Android entitlement/package mapping · Source: user failures after first deploy/on old artifact, patch v2, live CDN/OpenAI probe and complete automated suites

## Kết luận

Hai lỗi giữ `IN_PROGRESS`. Người dùng đã thử exact YouTube URL sau deploy đầu và vẫn thất bại; backend cần patch v2 rồi redeploy. Ảnh Profile từ bản Android chưa rebuild hiển thị rõ gói Miễn Phí/quota Free, nên Vi lượng và AI bị khóa đúng theo state cũ; alias fix chỉ có hiệu lực sau AAB mới.

- `BUG-2026-030`: patch v1 metadata fallback không đủ khi Render nhận anti-bot page không có metadata. V2 chỉ với anti-bot reason sẽ xác thực video ID 11 ký tự, dựng thumbnail CDN và gửi Vision; private/deleted/unavailable thật vẫn fail closed.
- `BUG-2026-031`: bản đang cài chưa chứa default aliases nên active entitlement với `mupy_premium:*` không trở thành `isPremium`, không chạy backend sync và mọi feature gate hiển thị Free. Source fix đã có; Current Offering và AAB mới vẫn cần runtime verification.

## Nguyên nhân và đường chạy

### YouTube

`POST /recipes/generate-from-url` gọi `fetch_url_content`. Với YouTube, backend tải canonical watch page, thử oEmbed và đọc `ytInitialPlayerResponse`. Patch v2 phân biệt anti-bot/egress reason với unavailable thật. Khi anti-bot page không còn title/description, thumbnail `i.ytimg.com` được dựng chỉ từ video ID hợp lệ và đưa vào cùng request GPT-4o; chữ trong ảnh được đánh dấu là dữ liệu không tin cậy.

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
- ADB xác nhận app đang cài trên BlueStacks là `com.ainutrition.app` version `1.0.0`/`versionCode=14`, installer `com.android.vending`. EAS xác nhận Production build `14` dùng commit `a9093e9`, là HEAD tại thời điểm điều tra ban đầu và không chứa alias fix.
- RevenueCat React Native SDK là `10.4.3`, đủ mới cho Test Store hiện hành.

## Implementation and verification

- Backend YouTube v1 thêm metadata extraction/merge. V2 bổ sung strict video-ID/CDN-thumbnail Vision chỉ cho allow-list anti-bot reason; private/deleted/unavailable và ID sai vẫn fail closed.
- RevenueCat: thêm ba default aliases trong mobile/backend, explicit non-secret aliases trong EAS production/preview và `.env.example`, đồng thời mở rộng contract tests cho đúng identifiers trong screenshot.
- Mobile: `test:v1` 79/79 PASS; `subscription:check`, `typecheck`, `i18n:check`, `quota:check`, `ui:check`, `theme:check` đều PASS.
- Live post-patch probe của exact YouTube URL có metadata/title và `source_reliability=high`.
- Sau deploy do người dùng xác nhận, production `GET /health` trả HTTP 200 và `environment=production`; health response không chứng minh running revision hoặc YouTube flow.
- Commit `44ad33c` chứa patch v1 và RevenueCat alias đã ở `origin/master`; backend v2 hiện là worktree change chưa commit/deploy.
- `git diff --check` PASS. Ruff không có sẵn trong Python environment local; CI lint chưa được chạy trong phiên này.
- User retest sau deploy v1: exact public URL vẫn báo unavailable; evidence này vượt local metadata test và dẫn tới patch v2.
- Exact thumbnail trả HTTP 200 `image/jpeg`, 47,453 bytes. Live GPT-4o Vision nhận diện “tôm sốt chanh dây”, confidence 0.9.
- Patch v2: URL/recipe/payment focused 17/17 PASS; full backend với Redis 7 thật 178/178 PASS.
- Subscription source recheck: `subscription:check`, `typecheck`, mobile 79/79 PASS. Screenshot old artifact hiển thị “Miễn Phí”, Free quota và khóa Vi lượng, phù hợp nhánh `isPremium=false` trước khi alias fix được cài.

## Required action và verification

1. Commit/push và redeploy backend patch v2, rồi chạy exact public URL và một private/deleted control; kiểm tra warning `youtube_playability_thumbnail_vision_fallback` nếu fallback xảy ra.
2. Trong RevenueCat dashboard, xác nhận Current Offering gắn đủ ba Android packages và Google Play base plans đang active cho tester.
3. Tạo Production AAB mới, cài từ Play test track, xác nhận ba `priceString`, card “Gói hiện tại” là Premium, Vi lượng/AI mở, purchase, restore, entitlement và backend sync. Test Store chỉ dùng development/debug build với Test Store key.

## Remaining risks

- Không có log reason từ deploy v1; v2 chỉ fallback cho marker chống bot đã allow-list. Nếu Render trả reason khác, request vẫn fail closed và cần log kỹ thuật mới.
- Ảnh RevenueCat là Product Catalog, chưa chứng minh Current Offering đang gắn package nào; alias mismatch trong app đã sửa nhưng Offering vẫn cần dashboard verification.
- EAS variable audit phản ánh cấu hình hiện tại; production artifact `14` đã được fingerprint theo version/installer/commit nhưng metadata hiện có không cho biết thời điểm từng environment variable được tạo.

## Liên kết owner

- [Bug/Success](../../04_QUALITY/BUGS.md)
- [Integrations](../../02_ARCHITECTURE/INTEGRATIONS.md)
- [Frontend](../../02_ARCHITECTURE/FRONTEND.md)
- [API flow](../../02_ARCHITECTURE/API_FLOW.md)
- [Test matrix](../../04_QUALITY/TEST_MATRIX.md)

## Cập nhật BUG-2026-031 · 2026-10-05

Người dùng xác nhận app hiện quota 300 scan và 60 recipe nhưng vẫn khóa tính năng Premium. Đây là trạng thái quota backend trên account đang đăng nhập; code trước đó còn yêu cầu mobile map lại `product_id` trước khi giữ `entitled=true`, dù backend đã trả entitlement hợp lệ. Giá lấy từ Current Offering không phải tín hiệu quyền. RevenueCat record/store context của người dùng chưa được kiểm tra trực tiếp.

Mobile hiện tôn trọng backend `entitled=true` gắn với subscription của user; SKU vẫn quyết định plan metadata/sync nhưng không phủ định entitlement backend. Backend resolver hỗ trợ Monthly/Annual/Lifetime khi provider dùng entitlement key khác và giữ SKU chưa biết fail closed. Bằng chứng tự động hiện tại: mobile `subscription:check`, `typecheck` PASS, `test:v1` 79/79; backend recipe/payment focused 16/16. AAB mới và account production vẫn cần retest.

Nghiệm thu tiếp theo: build/cài AAB Play mới; thử account Monthly/Annual/Lifetime có entitlement Production, xác nhận Profile, Scan, Recipes, restore và quota khớp; xác nhận account Free vẫn khóa. Test Store chỉ xác minh Test Store context, không thay bằng chứng Play Production.

## Cập nhật BUG-2026-030 · URL website và ảnh trực tiếp · 2026-10-05

Direct image response trước đây bị decode thành text nên không được đưa vào Vision. Backend hiện xác thực Content-Type và magic bytes cho JPEG/PNG/WebP/GIF, áp dụng giới hạn response và public URL/redirect validation hiện có, rồi chuyển ảnh qua data URL tới GPT-4o Vision. Regression bao phủ direct image, ảnh sai định dạng, generic recipe HTML và YouTube fallback. URL cụ thể của người dùng chưa được thử; website yêu cầu login, chặn bot hoặc private URL vẫn có thể không truy cập được và sẽ bị từ chối.

Phát hành cần cả backend Render (payment sync + URL/image parser) lẫn AAB Android mới (mobile Premium gate). Push GitHub/Render đơn thuần chỉ triển khai backend, không cập nhật JavaScript trong binary Play đã phát hành.
