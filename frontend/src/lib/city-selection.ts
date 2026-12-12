const STORAGE_KEY = 'foodapp_selected_city_slug';
const NAME_KEY = 'foodapp_selected_city_name';

export function getSelectedCitySlug(): string | null {
  if (typeof window === 'undefined') return null;
  return localStorage.getItem(STORAGE_KEY);
}

export function getSelectedCityName(): string | null {
  if (typeof window === 'undefined') return null;
  const name = localStorage.getItem(NAME_KEY)?.trim();
  return name ? name : null;
}

export function setSelectedCitySlug(slug: string, name?: string): void {
  if (typeof window === 'undefined') return;
  localStorage.setItem(STORAGE_KEY, slug);
  if (name?.trim()) localStorage.setItem(NAME_KEY, name.trim());
}
