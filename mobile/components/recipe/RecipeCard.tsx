import { memo } from "react";
import { Image, Pressable, StyleSheet, Text, View } from "react-native";
import { Bookmark, Clock, ImagePlus, MoreHorizontal, Users, X } from "lucide-react-native";
import { useTranslation } from "react-i18next";

import { colors, radius, spacing, typography } from "@/constants/theme";
import { getRecipeDisplayName } from "@/lib/recipe";
import type { RecipeLibraryView } from "@/lib/recipe-library";
import type { Recipe } from "@/types/api";

type RecipeCardProps = {
  recipe: Recipe;
  locale: string;
  view: RecipeLibraryView;
  width?: number;
  optimized?: boolean;
  onOpen: () => void;
  onTogglePin: () => void;
  onOpenCollections: () => void;
  onRemoveFromCollection?: () => void;
};

export const RecipeCard = memo(function RecipeCard({
  recipe,
  locale,
  view,
  width,
  optimized = false,
  onOpen,
  onTogglePin,
  onOpenCollections,
  onRemoveFromCollection,
}: RecipeCardProps) {
  const { t } = useTranslation("recipes");
  const name = getRecipeDisplayName(recipe, locale);
  const originKey = optimized ? "optimized" : recipe.name_source === "AI" ? "ai" : "saved";
  const isList = view === "list";

  return (
    <View style={[styles.card, isList ? styles.cardList : null, width ? { width } : null]}>
      <Pressable
        accessibilityHint={t("library.accessibility.holdToOrganize")}
        accessibilityLabel={t("accessibility.openRecipe", { name })}
        accessibilityRole="button"
        delayLongPress={350}
        onLongPress={onOpenCollections}
        onPress={onOpen}
        style={[styles.tapTarget, isList ? styles.tapTargetList : null]}
      >
        <View style={[styles.imageWrap, isList ? styles.imageWrapList : null]}>
          {recipe.image_url ? (
            <Image source={{ uri: recipe.image_url }} style={styles.image} />
          ) : (
            <View style={styles.imageFallback}><ImagePlus color={colors.primary} size={30} /></View>
          )}
          <View style={[styles.originBadge, originKey === "ai" ? styles.originBadgeAi : styles.originBadgeStandard]}>
            <Text style={styles.originBadgeText}>{t(`library.origin.${originKey}`)}</Text>
          </View>
        </View>

        <View style={styles.copy}>
          <Text numberOfLines={1} style={styles.title}>{name}</Text>
          <View style={styles.metaRow}>
            <View style={styles.metaItem}>
              <Clock color={colors.textMuted} size={14} />
              <Text style={styles.meta}>{recipe.cook_time_minutes ?? 0} {t("library.minutesShort")}</Text>
            </View>
            <View style={styles.metaItem}>
              <Users color={colors.textMuted} size={14} />
              <Text style={styles.meta}>{recipe.servings}</Text>
            </View>
          </View>
          <Text style={styles.calories}>{Math.round(recipe.kcal)} kcal</Text>
        </View>
      </Pressable>

      <Pressable
        accessibilityLabel={recipe.pinned ? t("accessibility.unpin") : t("accessibility.pin")}
        accessibilityRole="button"
        hitSlop={4}
        onPress={onTogglePin}
        style={styles.bookmarkButton}
      >
        <Bookmark color={colors.primaryCTA} fill={recipe.pinned ? colors.primaryCTA : "transparent"} size={20} />
      </Pressable>

      <Pressable
        accessibilityLabel={onRemoveFromCollection ? t("library.accessibility.removeFromCollection") : t("library.accessibility.organize")}
        accessibilityRole="button"
        hitSlop={4}
        onPress={onRemoveFromCollection ?? onOpenCollections}
        style={styles.moreButton}
      >
        {onRemoveFromCollection
          ? <X color={colors.accent} size={20} />
          : <MoreHorizontal color={colors.text} size={20} />}
      </Pressable>
    </View>
  );
});

const styles = StyleSheet.create({
  card: {
    borderRadius: radius.lg,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    overflow: "hidden",
  },
  cardList: {
    width: "100%",
    minHeight: 126,
  },
  tapTarget: {
    width: "100%",
  },
  tapTargetList: {
    flexDirection: "row",
  },
  imageWrap: {
    height: 104,
    backgroundColor: colors.surfaceMuted,
  },
  imageWrapList: {
    width: 116,
    height: 124,
  },
  image: {
    width: "100%",
    height: "100%",
  },
  imageFallback: {
    flex: 1,
    alignItems: "center",
    justifyContent: "center",
  },
  originBadge: {
    position: "absolute",
    left: spacing.sm,
    bottom: spacing.sm,
    minHeight: 24,
    borderRadius: radius.pill,
    justifyContent: "center",
    paddingHorizontal: spacing.sm,
  },
  originBadgeAi: {
    backgroundColor: colors.accentLavender,
  },
  originBadgeStandard: {
    backgroundColor: colors.primarySoft,
  },
  originBadgeText: {
    color: colors.lavenderText,
    fontSize: 10,
    fontWeight: "900",
  },
  copy: {
    flex: 1,
    minWidth: 0,
    gap: spacing.sm,
    padding: spacing.md,
  },
  title: {
    color: colors.text,
    fontSize: typography.body,
    fontWeight: "900",
  },
  metaRow: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.md,
  },
  metaItem: {
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.xs,
  },
  meta: {
    color: colors.textMuted,
    fontSize: 11,
    fontWeight: "700",
  },
  calories: {
    color: colors.primaryCTA,
    fontSize: typography.caption,
    fontWeight: "900",
  },
  bookmarkButton: {
    position: "absolute",
    right: spacing.xs,
    top: spacing.xs,
    width: 48,
    height: 48,
    borderRadius: radius.pill,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surface,
  },
  moreButton: {
    position: "absolute",
    left: spacing.xs,
    top: spacing.xs,
    width: 48,
    height: 48,
    borderRadius: radius.pill,
    alignItems: "center",
    justifyContent: "center",
    backgroundColor: colors.surface,
  },
});
