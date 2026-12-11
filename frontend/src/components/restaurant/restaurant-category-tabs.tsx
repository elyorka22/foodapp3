'use client';

import { clsx } from 'clsx';

export type MenuCategory = {
  id: string;
  name: string;
};

type Props = {
  categories: MenuCategory[];
  activeId: string;
  onChange: (id: string) => void;
  allLabel?: string;
};

export function RestaurantCategoryTabs({
  categories,
  activeId,
  onChange,
  allLabel = 'Hammasi',
}: Props) {
  if (categories.length === 0) return null;

  const tabs = [{ id: 'all', name: allLabel }, ...categories];

  return (
    <div className="scrollbar-hide sticky top-0 z-20 -mx-3 mb-4 flex items-center gap-2 overflow-x-auto bg-background/95 px-3 py-2.5 backdrop-blur-md">
      {tabs.map((tab) => {
        const active = activeId === tab.id;
        return (
          <button
            key={tab.id}
            type="button"
            onClick={() => onChange(tab.id)}
            className={clsx(
              'shrink-0 rounded-full border px-4 py-2 text-[15px] font-semibold transition-colors',
              active
                ? 'border-zinc-900 bg-zinc-900 text-white'
                : 'border-zinc-200 bg-white text-zinc-900 active:bg-zinc-100',
            )}
          >
            {tab.name}
          </button>
        );
      })}
    </div>
  );
}
