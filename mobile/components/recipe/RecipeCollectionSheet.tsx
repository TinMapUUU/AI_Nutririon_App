import { useEffect, useState } from "react";
import {
  KeyboardAvoidingView,
  Modal,
  Platform,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  TextInput,
  View,
} from "react-native";
import { useSafeAreaInsets } from "react-native-safe-area-context";
import { Check, FolderPlus, Plus, X } from "lucide-react-native";
import { useTranslation } from "react-i18next";

import { Button } from "@/components/ui/Button";
import { colors, radius, spacing, typography } from "@/constants/theme";
import { getRecipeDisplayName } from "@/lib/recipe";
import type { RecipeCollection } from "@/lib/recipe-library";
import type { Recipe } from "@/types/api";

type RecipeCollectionSheetProps = {
  visible: boolean;
  recipe: Recipe | null;
  locale: string;
  collections: RecipeCollection[];
  onClose: () => void;
  onCreateCollection: (name: string) => string | null;
  onDone: (selectedCollectionIds: string[]) => void;
};

export function RecipeCollectionSheet({
  visible,
  recipe,
  locale,
  collections,
  onClose,
  onCreateCollection,
  onDone,
}: RecipeCollectionSheetProps) {
  const { t } = useTranslation("recipes");
  const insets = useSafeAreaInsets();
  const [selectedIds, setSelectedIds] = useState<string[]>([]);
  const [newName, setNewName] = useState("");

  useEffect(() => {
    if (!visible) return;
    setSelectedIds(recipe
      ? collections.filter((collection) => collection.recipeIds.includes(recipe.id)).map((collection) => collection.id)
      : []);
    setNewName("");
  }, [collections, recipe, visible]);

  function toggleCollection(collectionId: string) {
    setSelectedIds((current) => current.includes(collectionId)
      ? current.filter((id) => id !== collectionId)
      : [...current, collectionId]);
  }

  function createCollection() {
    if (!newName.trim()) return;
    const id = onCreateCollection(newName.trim());
    if (id) {
      setSelectedIds((current) => [...current, id]);
      setNewName("");
    }
  }

  function finish() {
    onDone(selectedIds);
    onClose();
  }

  const recipeName = recipe ? getRecipeDisplayName(recipe, locale) : "";

  return (
    <Modal animationType="slide" onRequestClose={onClose} transparent visible={visible}>
      <KeyboardAvoidingView behavior={Platform.OS === "ios" ? "padding" : undefined} style={styles.root}>
        <Pressable accessibilityRole="button" onPress={onClose} style={styles.backdrop} />
        <View style={[styles.sheet, { paddingBottom: Math.max(insets.bottom, spacing.lg) + spacing.md }]}>
          <View style={styles.handle} />
          <View style={styles.header}>
            <View style={styles.headerCopy}>
              <Text style={styles.title}>
                {recipe
                  ? t("library.collectionSheet.title", { name: recipeName })
                  : t("library.collectionSheet.createTitle")}
              </Text>
              {recipe ? <Text style={styles.subtitle}>{t("library.collectionSheet.subtitle")}</Text> : null}
            </View>
            <Pressable accessibilityLabel={t("library.accessibility.close")} accessibilityRole="button" onPress={onClose} style={styles.close}>
              <X color={colors.text} size={22} />
            </Pressable>
          </View>

          <ScrollView contentContainerStyle={styles.content} keyboardShouldPersistTaps="handled">
            {recipe ? collections.map((collection) => {
              const selected = selectedIds.includes(collection.id);
              return (
                <Pressable
                  accessibilityRole="checkbox"
                  accessibilityState={{ checked: selected }}
                  key={collection.id}
                  onPress={() => toggleCollection(collection.id)}
                  style={styles.collectionRow}
                >
                  <View style={styles.folderIcon}><FolderPlus color={colors.primary} size={21} /></View>
                  <View style={styles.collectionCopy}>
                    <Text numberOfLines={1} style={styles.collectionName}>{collection.name}</Text>
                    <Text style={styles.collectionCount}>{t("library.collectionCount", { count: collection.recipeIds.length })}</Text>
                  </View>
                  <View style={[styles.checkbox, selected ? styles.checkboxSelected : null]}>
                    {selected ? <Check color={colors.ctaText} size={16} strokeWidth={3} /> : null}
                  </View>
                </Pressable>
              );
            }) : null}

            <View style={styles.newCollectionRow}>
              <TextInput
                accessibilityLabel={t("library.newCollectionPlaceholder")}
                autoCapitalize="sentences"
                onChangeText={setNewName}
                onSubmitEditing={createCollection}
                placeholder={t("library.newCollectionPlaceholder")}
                placeholderTextColor={colors.textMuted}
                returnKeyType="done"
                style={styles.newCollectionInput}
                value={newName}
              />
              <Pressable
                accessibilityLabel={t("library.createCollection")}
                accessibilityRole="button"
                disabled={!newName.trim()}
                onPress={createCollection}
                style={[styles.addButton, !newName.trim() ? styles.disabled : null]}
              >
                <Plus color={colors.ctaText} size={22} />
              </Pressable>
            </View>
          </ScrollView>

          <Button
            onPress={finish}
            style={styles.doneButton}
            title={recipe ? t("library.collectionSheet.done") : t("library.collectionSheet.closeAfterCreate")}
          />
        </View>
      </KeyboardAvoidingView>
    </Modal>
  );
}

const styles = StyleSheet.create({
  root: { flex: 1, justifyContent: "flex-end" },
  backdrop: { ...StyleSheet.absoluteFillObject, backgroundColor: colors.text, opacity: 0.32 },
  sheet: {
    maxHeight: "82%",
    borderTopLeftRadius: radius.xl,
    borderTopRightRadius: radius.xl,
    backgroundColor: colors.surface,
  },
  handle: {
    width: 44,
    height: 5,
    alignSelf: "center",
    marginTop: spacing.sm,
    borderRadius: radius.pill,
    backgroundColor: colors.border,
  },
  header: { flexDirection: "row", alignItems: "flex-start", gap: spacing.md, padding: spacing.lg },
  headerCopy: { flex: 1, gap: spacing.xs },
  title: { color: colors.text, fontSize: typography.subheading, fontWeight: "900" },
  subtitle: { color: colors.textMuted, fontSize: typography.caption },
  close: { width: 48, height: 48, alignItems: "center", justifyContent: "center", borderRadius: radius.pill },
  content: { gap: spacing.sm, paddingHorizontal: spacing.lg, paddingBottom: spacing.md },
  collectionRow: {
    minHeight: 64,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.md,
    borderWidth: 1,
    borderColor: colors.border,
    borderRadius: radius.md,
    paddingHorizontal: spacing.md,
  },
  folderIcon: { width: 40, height: 40, alignItems: "center", justifyContent: "center", borderRadius: radius.sm, backgroundColor: colors.primarySoft },
  collectionCopy: { flex: 1, minWidth: 0, gap: 2 },
  collectionName: { color: colors.text, fontSize: typography.body, fontWeight: "800" },
  collectionCount: { color: colors.textMuted, fontSize: typography.caption },
  checkbox: { width: 24, height: 24, alignItems: "center", justifyContent: "center", borderWidth: 2, borderColor: colors.border, borderRadius: 7 },
  checkboxSelected: { borderColor: colors.primaryCTA, backgroundColor: colors.primaryCTA },
  newCollectionRow: {
    minHeight: 56,
    flexDirection: "row",
    alignItems: "center",
    gap: spacing.sm,
    borderWidth: 1,
    borderStyle: "dashed",
    borderColor: colors.primary,
    borderRadius: radius.md,
    paddingLeft: spacing.md,
  },
  newCollectionInput: { flex: 1, minHeight: 52, color: colors.text, fontSize: typography.body },
  addButton: { width: 52, height: 52, alignItems: "center", justifyContent: "center", borderRadius: radius.md, backgroundColor: colors.primaryCTA },
  disabled: { opacity: 0.45 },
  doneButton: { marginHorizontal: spacing.lg },
});
