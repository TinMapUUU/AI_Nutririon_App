import { useCallback, useEffect, useState } from "react";
import {
  Alert,
  RefreshControl,
  ScrollView,
  StyleSheet,
  Text,
  View,
} from "react-native";

import { Button } from "@/components/ui/Button";
import { Card } from "@/components/ui/Card";
import { Input } from "@/components/ui/Input";
import { colors, spacing, typography } from "@/constants/theme";
import { useFoodStore } from "@/stores/foodStore";

export default function RecipesScreen() {
  const { recipes, fetchRecipes, createRecipe, isLoading, error } = useFoodStore();
  const [title, setTitle] = useState("");
  const [description, setDescription] = useState("");
  const [query, setQuery] = useState("");

  const load = useCallback(async () => {
    try {
      await fetchRecipes(query || undefined);
    } catch {
      // Error state is stored in foodStore and shown inline.
    }
  }, [fetchRecipes, query]);

  useEffect(() => {
    void load();
  }, [load]);

  async function handleCreate() {
    if (!title.trim()) {
      Alert.alert("Thieu ten cong thuc", "Nhap ten cong thuc truoc khi luu.");
      return;
    }

    try {
      await createRecipe({
        title: title.trim(),
        description: description.trim() || undefined,
        servings: 1,
      });
      setTitle("");
      setDescription("");
    } catch {
      Alert.alert("Luu that bai", "Khong the tao cong thuc.");
    }
  }

  return (
    <ScrollView
      contentContainerStyle={styles.content}
      refreshControl={<RefreshControl refreshing={isLoading} onRefresh={load} />}
    >
      <View>
        <Text style={styles.title}>Recipes</Text>
        <Text style={styles.subtitle}>Luu cong thuc rieng va tinh dinh duong theo serving.</Text>
      </View>

      <Card style={styles.form}>
        <Input label="Ten cong thuc" onChangeText={setTitle} placeholder="Uc ga ap chao" value={title} />
        <Input
          label="Mo ta"
          multiline
          onChangeText={setDescription}
          placeholder="Mo ta ngan ve mon an"
          value={description}
        />
        {error ? <Text style={styles.error}>{error}</Text> : null}
        <Button loading={isLoading} onPress={handleCreate} title="Luu cong thuc" />
      </Card>

      <Card style={styles.search}>
        <Input
          autoCapitalize="none"
          label="Tim cong thuc"
          onChangeText={setQuery}
          onSubmitEditing={load}
          placeholder="Nhap tu khoa"
          value={query}
        />
        <Button onPress={load} title="Tim" variant="secondary" />
      </Card>

      <View style={styles.list}>
        {recipes.length ? (
          recipes.map((recipe) => (
            <Card key={recipe.id} style={styles.recipeCard}>
              <Text style={styles.recipeTitle}>{recipe.title}</Text>
              {recipe.description ? <Text style={styles.recipeDescription}>{recipe.description}</Text> : null}
              <Text style={styles.recipeMeta}>
                {recipe.servings} serving
                {recipe.prep_time_min ? ` - Prep ${recipe.prep_time_min}m` : ""}
                {recipe.cook_time_min ? ` - Cook ${recipe.cook_time_min}m` : ""}
              </Text>
            </Card>
          ))
        ) : (
          <Card>
            <Text style={styles.empty}>Chua co cong thuc nao.</Text>
          </Card>
        )}
      </View>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  content: {
    padding: spacing.xl,
    gap: spacing.lg,
    backgroundColor: colors.background,
  },
  title: {
    color: colors.text,
    fontSize: typography.title,
    fontWeight: "900",
    paddingTop: spacing.lg,
  },
  subtitle: {
    color: colors.textMuted,
    fontSize: typography.body,
    marginTop: spacing.xs,
  },
  form: {
    gap: spacing.md,
  },
  search: {
    gap: spacing.md,
  },
  list: {
    gap: spacing.md,
  },
  recipeCard: {
    gap: spacing.xs,
  },
  recipeTitle: {
    color: colors.text,
    fontSize: typography.subheading,
    fontWeight: "900",
  },
  recipeDescription: {
    color: colors.textMuted,
    fontSize: typography.body,
    lineHeight: 21,
  },
  recipeMeta: {
    color: colors.primary,
    fontSize: typography.caption,
    fontWeight: "800",
  },
  empty: {
    color: colors.textMuted,
    textAlign: "center",
  },
  error: {
    color: colors.danger,
    fontSize: typography.caption,
    fontWeight: "700",
  },
});
