from fastapi import APIRouter
from app.api.v1 import account, auth, foods, food_logs, garden, recipes, profile, profiles, subscriptions, ai_scan, payments, languages, usage, nutrition, app_version, water_logs

api_router = APIRouter()

api_router.include_router(account.router, prefix="/account", tags=["account"])
api_router.include_router(auth.router, prefix="/auth", tags=["auth"])
api_router.include_router(profile.router, prefix="/profile", tags=["profile"])
api_router.include_router(profiles.router, prefix="/profiles", tags=["profiles"])
api_router.include_router(foods.router, prefix="/foods", tags=["foods"])
api_router.include_router(food_logs.router, prefix="/food-logs", tags=["food-logs"])
api_router.include_router(water_logs.router, prefix="/water-logs", tags=["water-logs"])
api_router.include_router(garden.router, prefix="/garden", tags=["garden"])
api_router.include_router(recipes.router, prefix="/recipes", tags=["recipes"])
api_router.include_router(ai_scan.router, prefix="/ai-scan", tags=["ai-scan"])
api_router.include_router(subscriptions.router, prefix="/subscriptions", tags=["subscriptions"])
api_router.include_router(payments.router, prefix="/payments", tags=["payments"])
api_router.include_router(usage.router, prefix="/usage", tags=["usage"])
api_router.include_router(languages.router, prefix="/languages", tags=["languages"])
api_router.include_router(nutrition.router, prefix="/nutrition", tags=["nutrition"])
api_router.include_router(app_version.router, prefix="/app", tags=["app"])
