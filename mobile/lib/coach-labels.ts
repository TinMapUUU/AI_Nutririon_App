export function constraintLabelKey(value: string): string {
  return value.trim().toLocaleLowerCase().replace(/[\s:-]+/g, "_");
}

export function formatCoachConstraintLabel(value: string, labels: Record<string, string>): string {
  const trimmed = value.trim();
  return labels[constraintLabelKey(trimmed)] ?? trimmed;
}
