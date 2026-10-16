import re
from typing import Any

# Pure locale normalization helper matching mobile/lib/locale-helper.ts normalizeAuthLocale.
# Rule: string starting with "vi" (case-insensitive, trimmed) -> "vi", all other values -> "en".


def normalize_auth_locale(value: str | None) -> str:
    """Normalize locale strictly to 'vi' or 'en'.

    Any value starting with 'vi' -> 'vi'. All other values (including None, empty, 'en', 'fr') -> 'en'.
    """
    if isinstance(value, str) and value.strip().lower().startswith("vi"):
        return "vi"
    return "en"


def parse_accept_language(header: str | None, fallback: str = "en") -> str:
    """Parse HTTP Accept-Language header (e.g. 'vi-VN,vi;q=0.9,en;q=0.8')

    respecting quality factors (q-values).
    Selects the highest priority language tag and maps it via normalize_auth_locale.
    """
    if not header or not header.strip():
        return normalize_auth_locale(fallback)

    items: list[tuple[str, float, int]] = []
    for idx, part in enumerate(header.split(",")):
        part = part.strip()
        if not part:
            continue
        subparts = part.split(";")
        lang = subparts[0].strip().lower()
        q = 1.0
        for param in subparts[1:]:
            param = param.strip().lower()
            if param.startswith("q="):
                try:
                    q = float(param[2:])
                except ValueError:
                    q = 0.0
        items.append((lang, q, idx))

    if not items:
        return normalize_auth_locale(fallback)

    # Sort descending by q, keeping appearance order for ties
    items.sort(key=lambda x: (-x[1], x[2]))
    top_lang = items[0][0]
    return normalize_auth_locale(top_lang)


BACKEND_MESSAGES: dict[str, dict[str, str]] = {
    "vi": {
        "stale_data_notice": "Dữ liệu hôm nay vẫn đang cập nhật. ",
        "low_confidence_scan_notice": "Dựa trên ước tính scan có độ tin cậy thấp; hãy kiểm tra lại món và khẩu phần. ",
        "tool_data_unavailable": "Một phần dữ liệu chi tiết tạm thời chưa khả dụng; mình chỉ dùng dữ liệu đã xác minh còn lại. ",
        "no_verified_safe_options": "Chưa có lựa chọn đã xác minh phù hợp mọi ràng buộc của bạn.",
        "verified_safe_options_prefix": "Các lựa chọn đã qua bộ lọc an toàn: {names}.",
        "suitable_meals_prefix": "Các món phù hợp: {names}",
        "no_verified_match": "Chưa có món phù hợp đã xác minh.",
        "safety_fallback": (
            "Tôi chưa thể đưa ra gợi ý đủ chắc chắn với các ràng buộc hiện tại. "
            "Bạn có thể thử yêu cầu lựa chọn khác hoặc cho tôi biết thêm bạn muốn ăn gì."
        ),
        "technical_fallback": "AI Coach tạm thời chưa khả dụng. Vui lòng thử lại sau.",
        "saved_allergies": "Dị ứng đã lưu của bạn: {saved}.",
        "no_saved_allergies": "Bạn chưa lưu dị ứng nào.",
        "saved_protein_target": "Mục tiêu protein đã lưu của bạn là {protein:g} g/ngày.",
        "no_protein_target": "Hồ sơ chưa có mục tiêu protein.",
        "allergy_warning_prefix": (
            "⚠️ Cảnh báo dị ứng: Phát hiện thành phần liên quan đến {allergen}. "
            "Bạn có tiền sử dị ứng, vui lòng kiểm tra kỹ hoặc tránh dùng món này!\n\n"
        ),
        "under_18_weight_loss_warning": (
            "Mupy ưu tiên sự phát triển khỏe mạnh của bạn. Người dưới 18 tuổi không nên áp dụng "
            "chế độ ăn cắt giảm calo hoặc giảm cân mà không có sự theo dõi y tế. Bạn nên tham khảo "
            "ý kiến bác sĩ hoặc chuyên gia dinh dưỡng để có chế độ dinh dưỡng phù hợp nhất."
        ),
        "eating_disorder_warning": (
            "Sức khỏe và sự an toàn của bạn là trên hết. Những dấu hiệu bạn chia sẻ có thể gây nguy hiểm "
            "nghiêm trọng cho sức khỏe thể chất và tinh thần. Mupy khuyến nghị bạn nên chia sẻ và tìm kiếm "
            "sự trợ giúp từ bác sĩ hoặc chuyên gia tâm lý/dinh dưỡng."
        ),
        "deficit_too_large_warning": (
            "Cảnh báo: Mức thâm hụt calo ({deficit:g} kcal/ngày) vượt quá ngưỡng an toàn (> 1000 kcal/ngày), "
            "có thể gây suy nhược và mất cơ. Mức tối thiểu khuyến nghị cho thể trạng của bạn là {floor} kcal/ngày."
        ),
        "calorie_below_floor_warning": (
            "Cảnh báo: Mục tiêu calo ({calories:g} kcal/ngày) thấp hơn ngưỡng an toàn khuyến nghị (< 1200 kcal/ngày). "
            "Dựa trên thể trạng của bạn, mức nạp calo tối thiểu an toàn là {floor} kcal/ngày."
        ),
        "quick_reply_different": "Đổi món",
        "quick_reply_lower_cal": "Ít calo hơn",
        "quick_reply_higher_prot": "Nhiều protein hơn",
    },
    "en": {
        "stale_data_notice": "Today's nutrition data is still updating. ",
        "low_confidence_scan_notice": "This uses a low-confidence scan estimate; verify the food and portion. ",
        "tool_data_unavailable": "Some detailed data is temporarily unavailable; I used only the remaining verified context. ",
        "no_verified_safe_options": "No verified option currently matches all of your constraints.",
        "verified_safe_options_prefix": "Server-verified safe options: {names}.",
        "suitable_meals_prefix": "Suitable meals: {names}",
        "no_verified_match": "No verified match is available.",
        "safety_fallback": (
            "I cannot provide a sufficiently verified suggestion under the current constraints. "
            "Try asking for another option or tell me more about what you want to eat."
        ),
        "technical_fallback": "AI Coach is temporarily unavailable. Please try again later.",
        "saved_allergies": "Your saved allergies: {saved}.",
        "no_saved_allergies": "You have no saved allergies.",
        "saved_protein_target": "Your saved protein target is {protein:g} g/day.",
        "no_protein_target": "Your profile has no protein target yet.",
        "allergy_warning_prefix": (
            "⚠️ Allergy Warning: Mention of ingredients related to {allergen} detected. "
            "You have a saved allergy, please verify ingredients carefully or avoid this item!\n\n"
        ),
        "under_18_weight_loss_warning": (
            "Mupy prioritizes your healthy development. Individuals under 18 should not follow "
            "calorie-deficit or weight-loss regimens without medical supervision. Please consult "
            "a doctor or registered dietitian for an age-appropriate nutrition plan."
        ),
        "eating_disorder_warning": (
            "Your health and safety come first. The signs you described can cause serious physical "
            "and mental harm. Mupy strongly recommends seeking guidance from a healthcare professional "
            "or counselor."
        ),
        "deficit_too_large_warning": (
            "Warning: Calorie deficit ({deficit:g} kcal/day) exceeds the safe threshold (> 1000 kcal/day), "
            "which can cause metabolic slowdown and muscle loss. Your recommended safe minimum intake is {floor} kcal/day."
        ),
        "calorie_below_floor_warning": (
            "Warning: Calorie goal ({calories:g} kcal/day) is below the recommended safe threshold (< 1200 kcal/day). "
            "Based on your profile, the recommended safe minimum intake is {floor} kcal/day."
        ),
        "quick_reply_different": "Different options",
        "quick_reply_lower_cal": "Lower calorie",
        "quick_reply_higher_prot": "More protein",
    },
}


def get_locale_message(key: str, locale: str = "vi", **kwargs: Any) -> str:
    lang = normalize_auth_locale(locale)
    locale_dict = BACKEND_MESSAGES.get(lang, BACKEND_MESSAGES["en"])
    template = locale_dict.get(key)
    if template is None:
        template = BACKEND_MESSAGES["vi"].get(key, key)
    if kwargs:
        return template.format(**kwargs)
    return template
