# Responsive UI và typography Android

> 2026-09-19 · Record: REVIEW · Scope: BUG-2026-026 safe area, typography, small-screen layout và Premium paywall · Source: user Closed Testing report, current source, executed local checks and Android bundle export

## Kết luận

`BUG-2026-026` đã được sửa ở mức code và đạt `AUTOMATED_TESTED`. Auth/Tabs có ownership safe-area rõ ràng, typography có hierarchy semantic, Dashboard và Paywall không còn dựa vào các ràng buộc gây clip chính. Chưa có device runtime nên bug giữ `FIXED`, UAT giữ `PENDING_USER_TEST`.

## Nguyên nhân và thay đổi

- Root đã có `SafeAreaProvider`, nhưng các route `headerShown: false` áp inset không đồng nhất: một số màn tự cộng, một số không có, OAuth callback thiếu inset. Auth/Tabs group nay áp inset một lần; padding con trùng được bỏ.
- Theme trước đây chỉ có năm font size và thiếu semantic line-height; Dashboard còn khóa greeting một dòng, dải ngày có tổng `minWidth` lớn hơn viewport nhỏ và action luôn nằm ngang.
- Paywall xếp ba plan dọc đúng trên phone nhưng CTA/disclosure/legal nằm ngoài `ScrollView`, dễ làm vùng nội dung bị bó hẹp khi chiều cao/font scale thay đổi. Footer nay thuộc vùng cuộn; plan card giảm padding có điều kiện trên màn hẹp/font scale lớn.
- `Button`/`Input` dùng label/body-small semantic, wrap/co tự nhiên và chỉ giới hạn multiplier ở control chật. Không tắt font scaling toàn cục.

RevenueCat integration, `premium_monthly`, `premium_annual`, `premium_lifetime`, entitlement, purchase/restore, API, authentication và state management không thay đổi.

## Evidence

- `npm.cmd run typecheck`: PASS.
- `npm.cmd run test:v1`: 75/75 PASS, gồm 4 responsive regression tests mới.
- `theme:check`, `i18n:check`, `ui:check`, `subscription:check`: PASS.
- `npx expo export --platform android --max-workers 1`: PASS; tạo Hermes Android bundle rồi artefact tạm được dọn.
- Source rescan: không có `allowFontScaling={false}`; single-line title còn lại thuộc Recipe card có truncation chủ đích.
- `gradlew assembleDebug`: chưa hoàn tất vì Gradle/Kotlin JVM daemon của môi trường crash hai lần, kể cả no-daemon/in-process; log không chỉ ra lỗi source của patch.

## Remaining risks

- Cần UAT trên Pixel 8, viewport nhỏ/lớn và Android font scale tăng để xác minh runtime/cutout thực.
- Chưa có APK debug mới từ máy hiện tại do JVM daemon crash; Android bundle đã build thành công nhưng không thay thế signed-artifact validation.

## Liên kết owner

- [Frontend](../../02_ARCHITECTURE/FRONTEND.md)
- [Bug](../../04_QUALITY/BUGS.md)
- [Test matrix](../../04_QUALITY/TEST_MATRIX.md)
- [User acceptance](../../04_QUALITY/USER_ACCEPTANCE.md)
