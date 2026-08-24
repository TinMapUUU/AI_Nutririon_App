import { memo } from "react";
import { Image, Pressable, StyleSheet, Text, View } from "react-native";
import { BookOpen, Plus } from "lucide-react-native";
import { useTranslation } from "react-i18next";

import { colors, radius, spacing, typography } from "@/constants/theme";
import type { RecipeCollection } from "@/lib/recipe-library";
import type { Recipe } from "@/types/api";

type RecipeCollectionCardProps = {
  collection?: RecipeCollection;
  recipes?: Recipe[];
  width: number;
  onPress: () => void;
};

export const RecipeCollectionCard = memo(function RecipeCollectionCard({
  collection,
  recipes = [],
  width,
  onPress,
}: RecipeCollectionCardProps) {
  const { t } = useTranslation("recipes");
  const isCreate = !collection;
  const collage = recipes.slice(0, 4);

  return (
    <Pressable
      accessibilityLabel={isCreate ? t("library.createCollection") : collection.name}
      accessibilityRole="button"
      onPress={onPress}
      style={({ pressed }) => [
        styles.card,
        isCreate ? styles.createCard : null,
        { width },
        pressed ? styles.pressed : null,
      ]}
    >
      {isCreate ? (
        <View style={styles.createIcon}>
          <Plus color={colors.primaryCTA} size={28} />
        </View>
      ) : (
        <View style={styles.collage}>
          {[0, 1, 2, 3].map((index) => {
            const recipe = collage[index];
            return recipe?.image_url ? (
              <Image key={`${recipe.id}-${index}`} source={{ uri: recipe.image_url }} style={styles.tile} />
            ) : (
              <View key={`fallback-${index}`} style={styles.tileFallback}>
                <BookOpen color={colors.primary} size={20} />
              </View>
            );
          })}
        </View>
      )}

      <View style={styles.copy}>
        <Text numberOfLines={1} style={[styles.name, isCreate ? styles.createName : null]}>
          {isCreate ? t("library.createCollection") : collection.name}
        </Text>
        {!isCreate ? (
          <Text style={styles.count}>{t("library.collectionCount", { count: collection.recipeIds.length })}</Text>
        ) : null}
      </View>
    </Pressable>
  );
});

const styles = StyleSheet.create({
  card: {
    overflow: "hidden",
    borderWidth: 1,
    borderColor: colors.border,
    borderRadius: radius.lg,
    backgroundColor: colors.surface,
  },
  createCard: {
    minHeight: 180,
    alignItems: "center",
    justifyContent: "center",
    borderStyle: "dashed",
    borderColor: colors.primary,
    backgroundColor: colors.primarySoft,
  },
  pressed: { opacity: 0.78 },
  collage: {
    height: 120,
    flexDirection: "row",
    flexWrap: "wrap",
    backgroundColor: colors.surfaceMuted,
  },
  tile: { width: "50%", height: "50%" },
  tileFallback: {
    width: "50%",
    height: "50%",
    alignItems: "center",
    justifyContent: "center",
    borderWidth: StyleSheet.hairlineWidth,
    borderColor: colors.border,
    backgroundColor: colors.primarySoft,
  },
  createIcon: {
    width: 56,
    height: 56,
    alignItems: "center",
    justifyContent: "center",
    borderRadius: radius.pill,
    backgroundColor: colors.surface,
  },
  copy: { gap: spacing.xs, padding: spacing.md },
  name: { color: colors.text, fontSize: typography.body, fontWeight: "900" },
  createName: { color: colors.primaryCTA, textAlign: "center" },
  count: { color: colors.textMuted, fontSize: typography.caption, fontWeight: "700" },
});
