#!/bin/bash
# reset_db.sh — Xóa sạch DB và tạo lại từ đầu
# Chạy: bash reset_db.sh

set -e

echo "⚠️  Sẽ XÓA TOÀN BỘ database ai_nutrition và tạo lại..."
read -p "Xác nhận? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
  echo "Hủy."
  exit 0
fi

echo "🔄 Đang drop database..."
docker exec ai-nutrition-app-db-1 psql -U postgres -c "DROP DATABASE IF EXISTS ai_nutrition;"
docker exec ai-nutrition-app-db-1 psql -U postgres -c "CREATE DATABASE ai_nutrition;"

echo "🔄 Chạy migration..."
cd backend
alembic downgrade base 2>/dev/null || true
alembic upgrade head

echo "✅ Done. Database đã được reset và migrate xong."
