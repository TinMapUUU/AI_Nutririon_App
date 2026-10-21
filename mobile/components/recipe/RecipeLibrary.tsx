import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import {
  ActivityIndicator,
  BackHandler,
  FlatList,
  Pressable,
  RefreshControl,
  StyleSheet,
  Text,
  TextInput,
  useWindowDimensions,
  View,
} from "react-native";
import {
  ArrowDownUp,
  ArrowLeft,
  BookOpen,
  Grid2X2,
  List,
  Plus,
  Search,
  Sparkles,
} from "lucide-react-native";
import { useTranslation } from "react-i18next";
import { useSafeAreaInsets } from "react-native-safe-area-context";

import { RecipeCard } from "@/components/recipe/RecipeCard";
import { RecipeCollectionCard } from "@/components/recipe/RecipeCollectionCard";
import { RecipeCollectionSheet } from "@/components/recipe/RecipeCollectionSheet";
import { Button } from "@/components/ui/Button";
import { colors, radius, spacing, typography } from "@/constants/theme";
import {
  createRecipeCollection,
  filterAndSortRecipes,
  updateRecipeCollectionMembership,
  type RecipeCollection,
  type RecipeLibraryFilter,
  type RecipeLibrarySort,
  type RecipeLibraryState,
  type RecipeLibraryView,
} from "@/lib/recipe-library";
import type { Recipe } from "@/types/api";

type RecipeLibraryProps = {
  recipes: Recipe[];
  locale: string;
  isLoading: boolean;
  error: string | null;
  libraryState: RecipeLibraryState;
  onLibraryStateChange: (updater: (current: RecipeLibraryState) => RecipeLibraryState) => void;
  onRefresh: () => void;
  onOpenRecipe: (recipe: Recipe) => void;
  onTogglePin: (recipe: Recipe) => void;
  onCreateRecipe: () => void;
};

type LibraryMode = "all" | "collections";

const FILTERS: RecipeLibraryFilter[] = ["all", "main", "dessert", "drink", "ai", "optimized", "favorite"];
const SORTS: RecipeLibrarySort[] = ["newest", "calories", "popular"];

export function RecipeLibrary({
  recipes,
  locale,
  isLoading,
  error,
  libraryState,
  onLibraryStateChange,
  onRefresh,
  onOpenRecipe,
  onTogglePin,
  onCreateRecipe,
}: RecipeLibraryProps) {
  const { t } = useTranslation("recipes");
  const insets = useSafeAreaInsets();
  const listPaddingBottom = 112 + insets.bottom;
  const { width } = useWindowDimensions();
  const searchInputRef = useRef<TextInput>(null);
  const allListRef = useRef<FlatList<Recipe>>(null);
  const collectionListRef = useRef<FlatList<RecipeCollection | "create">>(null);
  const scrollOffsets = useRef<Record<LibraryMode, number>>({ all: 0, collections: 0 });
  const [mode, setMode] = useState<LibraryMode>("all");
  const [query, setQuery] = useState("");
  const [filter, setFilter] = useState<RecipeLibraryFilter>("all");
  const [sort, setSort] = useState<RecipeLibrarySort>("newest");
  const [view, setView] = useState<RecipeLibraryView>("grid");
  const [sheetRecipe, setSheetRecipe] = useState<Recipe | null>(null);
  const [sheetVisible, setSheetVisible] = useState(false);
  const [selectedCollectionId, setSelectedCollectionId] = useState<string | null>(null);

  const contentWidth = Math.min(width, 760) - spacing.lg * 2;
  const gridCardWidth = Math.max(140, Math.floor((contentWidth - spacing.md) / 2));
  const optimizedIds = useMemo(() => new Set(libraryState.optimizedRecipeIds), [libraryState.optimizedRecipeIds]);
  const recipeById = useMemo(() => new Map(recipes.map((recipe) => [recipe.id, recipe])), [recipes]);
  const filteredRecipes = useMemo(() => filterAndSortRecipes(recipes, {
    query,
    filter,
    sort,
    locale,
    optimizedRecipeIds: libraryState.optimizedRecipeIds,
  }), [filter, libraryState.optimizedRecipeIds, locale, query, recipes, sort]);
  const recentRecipes = useMemo(() => {
    const ids = libraryState.recentRecipeIds.length
      ? libraryState.recentRecipeIds
      : [...recipes].sort((left, right) => Date.parse(right.updated_at) - Date.parse(left.updated_at)).map((recipe) => recipe.id);
    return ids.flatMap((id) => recipeById.get(id) ?? []).slice(0, 8);
  }, [libraryState.recentRecipeIds, recipeById, recipes]);
  const selectedCollection = libraryState.collections.find((collection) => collection.id === selectedCollectionId) ?? null;
  const selectedCollectionRecipes = selectedCollection
    ? selectedCollection.recipeIds.flatMap((id) => recipeById.get(id) ?? [])
    : [];

  useEffect(() => {
    if (!selectedCollectionId) return undefined;
    const subscription = BackHandler.addEventListener("hardwareBackPress", () => {
      setSelectedCollectionId(null);
      return true;
    });
    return () => subscription.remove();
  }, [selectedCollectionId]);

  useEffect(() => {
    const frame = requestAnimationFrame(() => {
      const target = mode === "all" ? allListRef.current : collectionListRef.current;
      target?.scrollToOffset({ offset: scrollOffsets.current[mode], animated: false });
    });
    return () => cancelAnimationFrame(frame);
  }, [mode]);

  const switchMode = useCallback((nextMode: LibraryMode) => {
    setSelectedCollectionId(null);
    setMode(nextMode);
  }, []);

  function openRecipe(recipe: Recipe) {
    onLibraryStateChange((current) => ({
      ...current,
      recentRecipeIds: [recipe.id, ...current.recentRecipeIds.filter((id) => id !== recipe.id)].slice(0, 12),
    }));
    onOpenRecipe(recipe);
  }

  function openCollectionSheet(recipe: Recipe | null) {
    setSheetRecipe(recipe);
    setSheetVisible(true);
  }

  function createCollection(name: string): string | null {
    if (!name.trim()) return null;
    const collection = createRecipeCollection(name, sheetRecipe?.id);
    onLibraryStateChange((current) => ({ ...current, collections: [...current.collections, collection] }));
    return collection.id;
  }

  function saveMembership(selectedIds: string[]) {
    if (!sheetRecipe) return;
    onLibraryStateChange((current) => ({
      ...current,
      collections: updateRecipeCollectionMembership(current.collections, sheetRecipe.id, selectedIds),
    }));
  }

  function removeFromSelectedCollection(recipe: Recipe) {
    if (!selectedCollection) return;
    const selectedIds = libraryState.collections
      .filter((collection) => collection.id !== selectedCollection.id && collection.recipeIds.includes(recipe.id))
      .map((collection) => collection.id);
    onLibraryStateChange((current) => ({
      ...current,
      collections: updateRecipeCollectionMembership(current.collections, recipe.id, selectedIds),
    }));
  }

  const renderRecipe = useCallback(({ item }: { item: Recipe }) => (
    <RecipeCard
      locale={locale}
      onOpen={() => openRecipe(item)}
      onOpenCollections={() => openCollectionSheet(item)}
      onTogglePin={() => onTogglePin(item)}
      optimized={optimizedIds.has(item.id)}
      recipe={item}
      view={view}
      width={view === "grid" ? gridCardWidth : undefined}
    />
  // eslint-disable-next-line react-hooks/exhaustive-deps
  ), [gridCardWidth, locale, onTogglePin, optimizedIds, view]);

  if (selectedCollection) {
    return (
      <View style={styles.root}>
        <View style={styles.detailHeader}>
          <Pressable accessibilityLabel={t("library.accessibility.back")} accessibilityRole="button" onPress={() => setSelectedCollectionId(null)} style={styles.iconButton}>
            <ArrowLeft color={colors.text} size={24} />
          </Pressable>
          <View style={styles.detailHeaderCopy}>
            <Text numberOfLines={1} style={styles.detailTitle}>{selectedCollection.name}</Text>
            <Text style={styles.countText}>{t("library.collectionCount", { count: selectedCollectionRecipes.length })}</Text>
          </View>
        </View>
        <FlatList
          columnWrapperStyle={styles.column}
          contentContainerStyle={[styles.listContent, { paddingBottom: listPaddingBottom }, !selectedCollectionRecipes.length ? styles.grow : null]}
          data={selectedCollectionRecipes}
          key="collection-detail-grid"
          keyExtractor={(item) => item.id}
          ListEmptyComponent={<EmptyState kind="collectionDetail" onAction={() => setSelectedCollectionId(null)} />}
          numColumns={2}
          refreshControl={<RefreshControl refreshing={isLoading} onRefresh={onRefresh} />}
          renderItem={({ item }) => (
            <RecipeCard
              locale={locale}
              onOpen={() => openRecipe(item)}
              onOpenCollections={() => openCollectionSheet(item)}
              onRemoveFromCollection={() => removeFromSelectedCollection(item)}
              onTogglePin={() => onTogglePin(item)}
              optimized={optimizedIds.has(item.id)}
              recipe={item}
              view="grid"
              width={gridCardWidth}
            />
          )}
        />
        <RecipeCollectionSheet
          collections={libraryState.collections}
          locale={locale}
          onClose={() => setSheetVisible(false)}
          onCreateCollection={createCollection}
          onDone={saveMembership}
          recipe={sheetRecipe}
          visible={sheetVisible}
        />
      </View>
    );
  }

  return (
    <View style={styles.root}>
      <View style={styles.topBar}>
        <View>
          <Text style={styles.pageTitle}>{t("library.title")}</Text>
          <Text style={styles.countText}>{t("library.count", { count: recipes.length })}</Text>
        </View>
        <Pressable accessibilityLabel={t("actions.search")} accessibilityRole="button" onPress={() => searchInputRef.current?.focus()} style={styles.iconButton}>
          <Search color={colors.primaryCTA} size={24} />
        </Pressable>
      </View>

      <View style={styles.segmented}>
        {(["all", "collections"] as LibraryMode[]).map((item) => (
          <Pressable accessibilityRole="tab" accessibilityState={{ selected: mode === item }} key={item} onPress={() => switchMode(item)} style={[styles.segment, mode === item ? styles.segmentActive : null]}>
            <Text style={[styles.segmentText, mode === item ? styles.segmentTextActive : null]}>{t(`library.tabs.${item}`)}</Text>
          </Pressable>
        ))}
      </View>

      {mode === "all" ? (
        <>
          <View style={styles.controls}>
            <View style={styles.searchBox}>
              <Search color={colors.textMuted} size={20} />
              <TextInput
                autoCapitalize="none"
                onChangeText={setQuery}
                placeholder={t("library.searchPlaceholder")}
                placeholderTextColor={colors.textMuted}
                ref={searchInputRef}
                returnKeyType="search"
                style={styles.searchInput}
                value={query}
              />
            </View>
            <FlatList
              contentContainerStyle={styles.chips}
              data={FILTERS}
              horizontal
              keyExtractor={(item) => item}
              renderItem={({ item }) => (
                <Pressable accessibilityRole="button" onPress={() => setFilter(item)} style={[styles.chip, filter === item ? styles.chipActive : null]}>
                  <Text style={[styles.chipText, filter === item ? styles.chipTextActive : null]}>{t(`library.filters.${item}`)}</Text>
                </Pressable>
              )}
              showsHorizontalScrollIndicator={false}
            />
            <View style={styles.toolbar}>
              <Pressable
                accessibilityLabel={t("library.sort.label")}
                accessibilityRole="button"
                onPress={() => setSort((current) => SORTS[(SORTS.indexOf(current) + 1) % SORTS.length] ?? "newest")}
                style={styles.sortButton}
              >
                <ArrowDownUp color={colors.primaryCTA} size={18} />
                <Text numberOfLines={1} style={styles.sortText}>{t(`library.sort.${sort}`)}</Text>
              </Pressable>
              <View style={styles.viewToggle}>
                <Pressable accessibilityLabel={t("library.view.grid")} accessibilityRole="button" onPress={() => setView("grid")} style={[styles.viewButton, view === "grid" ? styles.viewButtonActive : null]}>
                  <Grid2X2 color={view === "grid" ? colors.ctaText : colors.textMuted} size={19} />
                </Pressable>
                <Pressable accessibilityLabel={t("library.view.list")} accessibilityRole="button" onPress={() => setView("list")} style={[styles.viewButton, view === "list" ? styles.viewButtonActive : null]}>
                  <List color={view === "list" ? colors.ctaText : colors.textMuted} size={20} />
                </Pressable>
              </View>
            </View>
          </View>
          {error ? <Text style={styles.error}>{error}</Text> : null}
          <FlatList
            columnWrapperStyle={view === "grid" ? styles.column : undefined}
            contentContainerStyle={[styles.listContent, { paddingBottom: listPaddingBottom }, !filteredRecipes.length ? styles.grow : null]}
            data={filteredRecipes}
            key={`recipe-${view}`}
            keyExtractor={(item) => item.id}
            ListEmptyComponent={!isLoading ? <EmptyState kind={recipes.length ? "results" : "recipes"} onAction={onCreateRecipe} /> : null}
            ListHeaderComponent={recentRecipes.length && !query && filter === "all" ? (
              <View style={styles.recentSection}>
                <Text style={styles.sectionTitle}>{t("library.recent")}</Text>
                <FlatList
                  contentContainerStyle={styles.recentList}
                  data={recentRecipes}
                  horizontal
                  keyExtractor={(item) => `recent-${item.id}`}
                  renderItem={({ item }) => (
                    <RecipeCard
                      locale={locale}
                      onOpen={() => openRecipe(item)}
                      onOpenCollections={() => openCollectionSheet(item)}
                      onTogglePin={() => onTogglePin(item)}
                      optimized={optimizedIds.has(item.id)}
                      recipe={item}
                      view="grid"
                      width={gridCardWidth}
                    />
                  )}
                  showsHorizontalScrollIndicator={false}
                />
                <Text style={styles.sectionTitle}>{t("library.allCount", { count: filteredRecipes.length })}</Text>
              </View>
            ) : filteredRecipes.length ? <Text style={styles.sectionTitle}>{t("library.allCount", { count: filteredRecipes.length })}</Text> : null}
            numColumns={view === "grid" ? 2 : 1}
            onScroll={(event) => { scrollOffsets.current.all = event.nativeEvent.contentOffset.y; }}
            ref={allListRef}
            refreshControl={<RefreshControl refreshing={isLoading} onRefresh={onRefresh} />}
            renderItem={renderRecipe}
            scrollEventThrottle={80}
          />
        </>
      ) : (
        <>
          {error ? <Text style={styles.error}>{error}</Text> : null}
          <FlatList
            columnWrapperStyle={styles.column}
            contentContainerStyle={[styles.listContent, { paddingBottom: listPaddingBottom }, !libraryState.collections.length ? styles.grow : null]}
            data={[...libraryState.collections, "create" as const]}
            key="collection-grid"
            keyExtractor={(item) => typeof item === "string" ? item : item.id}
            ListHeaderComponent={!libraryState.collections.length ? <EmptyState kind="collections" onAction={() => openCollectionSheet(null)} /> : null}
            numColumns={2}
            onScroll={(event) => { scrollOffsets.current.collections = event.nativeEvent.contentOffset.y; }}
            ref={collectionListRef}
            refreshControl={<RefreshControl refreshing={isLoading} onRefresh={onRefresh} />}
            renderItem={({ item }) => item === "create" ? (
              <RecipeCollectionCard onPress={() => openCollectionSheet(null)} width={gridCardWidth} />
            ) : (
              <RecipeCollectionCard
                collection={item}
                onPress={() => setSelectedCollectionId(item.id)}
                recipes={item.recipeIds.flatMap((id) => recipeById.get(id) ?? [])}
                width={gridCardWidth}
              />
            )}
            scrollEventThrottle={80}
          />
        </>
      )}

      {isLoading && !recipes.length ? <ActivityIndicator color={colors.primary} style={styles.loading} /> : null}
      <Pressable accessibilityLabel={t("actions.create")} accessibilityRole="button" onPress={onCreateRecipe} style={[styles.fab, { bottom: 92 + insets.bottom }]}>
        <Plus color={colors.ctaText} size={28} />
      </Pressable>
      <RecipeCollectionSheet
        collections={libraryState.collections}
        locale={locale}
        onClose={() => setSheetVisible(false)}
        onCreateCollection={createCollection}
        onDone={saveMembership}
        recipe={sheetRecipe}
        visible={sheetVisible}
      />
    </View>
  );
}

function EmptyState({ kind, onAction }: { kind: "recipes" | "results" | "collections" | "collectionDetail"; onAction: () => void }) {
  const { t } = useTranslation("recipes");
  const icon = kind === "results" ? <Search color={colors.lavenderText} size={42} />
    : kind === "collections" ? <BookOpen color={colors.lavenderText} size={42} />
    : <Sparkles color={colors.lavenderText} size={42} />;
  return (
    <View style={styles.emptyState}>
      <View style={styles.emptyIllustration}>{icon}</View>
      <Text style={styles.emptyTitle}>{t(`library.empty.${kind}.title`)}</Text>
      <Text style={styles.emptyText}>{t(`library.empty.${kind}.text`)}</Text>
      {kind === "collections" ? <Text style={styles.examples}>{t("library.empty.collections.examples")}</Text> : null}
      {kind !== "results" ? <Button onPress={onAction} style={styles.emptyButton} title={t(`library.empty.${kind}.action`)} /> : null}
    </View>
  );
}

const styles = StyleSheet.create({
  root: { flex: 1, backgroundColor: colors.background },
  topBar: { flexDirection: "row", alignItems: "center", justifyContent: "space-between", paddingHorizontal: spacing.lg, paddingTop: spacing.lg, paddingBottom: spacing.md },
  pageTitle: { color: colors.primaryCTA, fontSize: typography.heading, fontWeight: "900" },
  countText: { color: colors.textMuted, fontSize: typography.caption, fontWeight: "700" },
  iconButton: { width: 48, height: 48, alignItems: "center", justifyContent: "center", borderRadius: radius.pill, backgroundColor: colors.surface },
  segmented: { flexDirection: "row", marginHorizontal: spacing.lg, marginBottom: spacing.md, borderRadius: radius.md, backgroundColor: colors.surfaceMuted, padding: spacing.xs },
  segment: { flex: 1, minHeight: 44, alignItems: "center", justifyContent: "center", borderRadius: radius.sm },
  segmentActive: { backgroundColor: colors.primaryCTA },
  segmentText: { color: colors.textMuted, fontSize: typography.body, fontWeight: "800" },
  segmentTextActive: { color: colors.ctaText },
  controls: { gap: spacing.sm, paddingHorizontal: spacing.lg, paddingBottom: spacing.md },
  searchBox: { minHeight: 48, flexDirection: "row", alignItems: "center", gap: spacing.sm, borderWidth: 1, borderColor: colors.border, borderRadius: radius.md, backgroundColor: colors.surface, paddingHorizontal: spacing.md },
  searchInput: { flex: 1, minHeight: 46, color: colors.text, fontSize: typography.body },
  chips: { gap: spacing.sm },
  chip: { minHeight: 40, justifyContent: "center", borderWidth: 1, borderColor: colors.border, borderRadius: radius.pill, backgroundColor: colors.surface, paddingHorizontal: spacing.md },
  chipActive: { borderColor: colors.primaryCTA, backgroundColor: colors.primarySoft },
  chipText: { color: colors.textMuted, fontSize: typography.caption, fontWeight: "800" },
  chipTextActive: { color: colors.primaryCTA },
  toolbar: { flexDirection: "row", alignItems: "center", justifyContent: "space-between" },
  sortButton: { minHeight: 44, maxWidth: "70%", flexDirection: "row", alignItems: "center", gap: spacing.sm, borderRadius: radius.sm, paddingHorizontal: spacing.sm },
  sortText: { color: colors.primaryCTA, fontSize: typography.caption, fontWeight: "800" },
  viewToggle: { flexDirection: "row", overflow: "hidden", borderWidth: 1, borderColor: colors.border, borderRadius: radius.sm },
  viewButton: { width: 44, height: 44, alignItems: "center", justifyContent: "center", backgroundColor: colors.surface },
  viewButtonActive: { backgroundColor: colors.primaryCTA },
  listContent: { gap: spacing.md, alignSelf: "center", width: "100%", maxWidth: 760, paddingHorizontal: spacing.lg, paddingBottom: 112 },
  grow: { flexGrow: 1 },
  column: { gap: spacing.md },
  recentSection: { gap: spacing.md, marginBottom: spacing.md },
  recentList: { gap: spacing.md },
  sectionTitle: { color: colors.text, fontSize: typography.subheading, fontWeight: "900", paddingTop: spacing.sm },
  detailHeader: { flexDirection: "row", alignItems: "center", gap: spacing.md, padding: spacing.lg },
  detailHeaderCopy: { flex: 1, minWidth: 0 },
  detailTitle: { color: colors.text, fontSize: typography.heading, fontWeight: "900" },
  error: { color: colors.danger, fontSize: typography.caption, paddingHorizontal: spacing.lg, paddingBottom: spacing.sm },
  emptyState: { flex: 1, alignItems: "center", justifyContent: "center", gap: spacing.sm, padding: spacing.xl },
  emptyIllustration: { width: 92, height: 92, alignItems: "center", justifyContent: "center", borderRadius: radius.xl, backgroundColor: colors.accentLavender },
  emptyTitle: { color: colors.text, fontSize: typography.subheading, fontWeight: "900", textAlign: "center" },
  emptyText: { maxWidth: 360, color: colors.textMuted, fontSize: typography.body, lineHeight: 22, textAlign: "center" },
  examples: { color: colors.primaryCTA, fontSize: typography.caption, fontWeight: "800", textAlign: "center" },
  emptyButton: { minWidth: 180, marginTop: spacing.sm },
  loading: { position: "absolute", alignSelf: "center", top: "55%" },
  fab: { position: "absolute", right: spacing.lg, bottom: spacing.xl, width: 56, height: 56, alignItems: "center", justifyContent: "center", borderRadius: radius.pill, backgroundColor: colors.primaryCTA },
});
