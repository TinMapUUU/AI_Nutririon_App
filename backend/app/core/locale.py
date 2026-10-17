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
        "verified_safe_options_prefix": "Các lựa chọn đã qua bộ lọc an toàn: {names}.",
        "suitable_meals_prefix": "Các món phù hợp: {names}.",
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
        "direct_calorie_answer": (
            "Dựa trên mục tiêu dinh dưỡng của bạn (mục tiêu: {daily_calories:g} kcal/ngày, "
            "còn lại hôm nay: {remaining_calories:g} kcal), bạn có thể lựa chọn các món ăn giàu dinh dưỡng, "
            "cân bằng protein và rau củ phù hợp với thể trạng."
        ),
        "direct_calorie_answer_provisional": (
            "Bạn hiện chưa thiết lập mục tiêu calo cụ thể hoặc các số liệu dinh dưỡng hiện tại chỉ là ước tính tạm thời. "
            "Hãy hoàn thiện hồ sơ mục tiêu (chiều cao, cân nặng, độ tuổi) để nhận kế hoạch calo chính xác và gợi ý bữa ăn phù hợp nhất."
        ),
        "diet_warning_prefix": (
            "⚠️ Lưu ý chế độ ăn: Phát hiện thành phần có thể không phù hợp với chế độ ăn ({diet}) của bạn. "
            "Vui lòng cân nhắc điều chỉnh khi chuẩn bị món ăn.\n\n"
        ),
        "diabetes_warning": (
            "⚠️ Lưu ý sức khỏe: Với người có tình trạng tiểu đường, nên ưu tiên thực phẩm có chỉ số đường huyết (GI) thấp, "
            "kiểm soát lượng carbohydrate nạp vào trong mỗi bữa ăn.\n\n"
        ),
        "kidney_warning": (
            "⚠️ Lưu ý sức khỏe: Với người có bệnh lý về thận, cần chú ý kiểm soát lượng protein, natri, "
            "kali và phốt pho theo chỉ định của bác sĩ chuyên khoa.\n\n"
        ),
        "cautious_unspecified_age_warning": (
            "Lưu ý an toàn: Hồ sơ của bạn chưa có thông tin độ tuổi. Nếu bạn dưới 18 tuổi, Mupy khuyến nghị không nên áp dụng "
            "chế độ cắt giảm calo hoặc giảm cân mà không có sự theo dõi của chuyên gia y tế. Vui lòng cập nhật độ tuổi trong "
            "hồ sơ để nhận tư vấn phù hợp nhất."
        ),
        "provisional_goal_notice": (
            "Đây là ước tính tạm thời do hồ sơ chưa đầy đủ. Hãy thiết lập hồ sơ chi tiết (chiều cao, cân nặng, độ tuổi) "
            "để nhận mục tiêu chính xác."
        ),
        "target_date_expired_warning": (
            "Cảnh báo: Ngày mục tiêu đã qua hoặc là hôm nay nhưng bạn vẫn còn chênh lệch cân nặng so với mục tiêu. "
            "Vui lòng cập nhật lại ngày mục tiêu thực tế hơn để đảm bảo lộ trình dinh dưỡng an toàn."
        ),
        "quick_reply_different": "Đổi món",
        "quick_reply_lower_cal": "Ít calo hơn",
        "quick_reply_higher_prot": "Nhiều protein hơn",
    },
    "en": {
        "stale_data_notice": "Today's nutrition data is still updating. ",
        "low_confidence_scan_notice": "This uses a low-confidence scan estimate; verify the food and portion. ",
        "tool_data_unavailable": "Some detailed data is temporarily unavailable; I used only the remaining verified context. ",
        "verified_safe_options_prefix": "Server-verified safe options: {names}.",
        "suitable_meals_prefix": "Suitable meals: {names}.",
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
        "direct_calorie_answer": (
            "Based on your nutritional goals (daily target: {daily_calories:g} kcal/day, "
            "remaining today: {remaining_calories:g} kcal), prioritize nutrient-dense meals "
            "balancing protein and vegetables to support your daily energy needs."
        ),
        "direct_calorie_answer_provisional": (
            "You do not have a personalized calorie goal set yet, or current figures are provisional estimates. "
            "Please complete your profile goals (height, weight, age) to receive an accurate calorie plan and tailored meal recommendations."
        ),
        "diet_warning_prefix": (
            "⚠️ Dietary Notice: Mention of ingredients that may conflict with your ({diet}) diet detected. "
            "Please verify ingredients or adjust preparation.\n\n"
        ),
        "diabetes_warning": (
            "⚠️ Health Notice: For diabetes management, prioritize low-glycemic index foods "
            "and monitor carbohydrate portions per meal.\n\n"
        ),
        "kidney_warning": (
            "⚠️ Health Notice: For kidney conditions, monitor and regulate protein, sodium, "
            "potassium, and phosphorus intake as guided by your physician.\n\n"
        ),
        "cautious_unspecified_age_warning": (
            "Safety Notice: Your profile does not specify an age. If you are under 18, Mupy recommends "
            "not following calorie-deficit or weight-loss regimens without medical supervision. "
            "Please update your age in your profile for age-appropriate guidance."
        ),
        "provisional_goal_notice": (
            "This is a provisional estimate due to incomplete profile. Please set up your detailed "
            "profile (height, weight, age) for an accurate goal."
        ),
        "target_date_expired_warning": (
            "Warning: The target date has already passed or is today, but there is still a difference between your current and target weight. "
            "Please update your target date for a realistic and safe nutritional plan."
        ),
        "quick_reply_different": "Different options",
        "quick_reply_lower_cal": "Lower calorie",
        "quick_reply_higher_prot": "More protein",
    },
}


def get_locale_message(key: str, locale: str = "en", **kwargs: Any) -> str:
    lang = normalize_auth_locale(locale)
    locale_dict = BACKEND_MESSAGES.get(lang, BACKEND_MESSAGES["en"])
    template = locale_dict.get(key)
    if template is None:
        template = BACKEND_MESSAGES["en"].get(key, BACKEND_MESSAGES["vi"].get(key, key))
    if kwargs:
        return template.format(**kwargs)
    return template
