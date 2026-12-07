/** Keys match customer home service tiles (web HomeServiceGrid). */
export const HOME_SERVICE_CARD_KEYS = [
  'flowers',
  'cosmetics',
  'pharmacy',
  'restaurants',
  'products',
  'moreTop',
  'moreBottom',
] as const;

export type HomeServiceCardKey = (typeof HOME_SERVICE_CARD_KEYS)[number];

export type HomeServiceCardLayout = {
  imageUrl: string;
  widthPercent: number;
  right: number;
  bottom: number;
  /** Degrees, negative = counter-clockwise (slight tilt). */
  rotate: number;
};

export type HomeServiceCards = Record<HomeServiceCardKey, HomeServiceCardLayout>;

const ASSET_VER = 'v6';

function defaultAsset(file: string): string {
  return `/assets/home-services/${file}?${ASSET_VER}`;
}

/** Defaults match live foodapp.uz home_service_cards (Control-tuned). */
export const DEFAULT_HOME_SERVICE_CARDS: HomeServiceCards = {
  flowers: {
    imageUrl: defaultAsset('flowers.png'),
    widthPercent: 80,
    right: -18,
    bottom: -16,
    rotate: -30,
  },
  cosmetics: {
    imageUrl: defaultAsset('cosmetics.png'),
    widthPercent: 75,
    right: -12,
    bottom: -27,
    rotate: 0,
  },
  pharmacy: {
    imageUrl: defaultAsset('pharmacy.png'),
    widthPercent: 80,
    right: -12,
    bottom: -29,
    rotate: 0,
  },
  restaurants: {
    imageUrl: defaultAsset('restaurants.png'),
    widthPercent: 56,
    right: -13,
    bottom: -27,
    rotate: 1,
  },
  products: {
    imageUrl: defaultAsset('products.png'),
    widthPercent: 103,
    right: -19,
    bottom: -38,
    rotate: -1,
  },
  moreTop: {
    imageUrl: '',
    widthPercent: 64,
    right: 26,
    bottom: 6,
    rotate: -8,
  },
  moreBottom: {
    imageUrl: '',
    widthPercent: 64,
    right: -8,
    bottom: -8,
    rotate: 7,
  },
};

function clamp(n: number, min: number, max: number): number {
  if (Number.isNaN(n)) return min;
  return Math.min(max, Math.max(min, n));
}

function asNumber(value: unknown, fallback: number): number {
  if (typeof value === 'number' && Number.isFinite(value)) return value;
  if (typeof value === 'string' && value.trim() !== '') {
    const n = Number(value);
    if (Number.isFinite(n)) return n;
  }
  return fallback;
}

function isPreviousStackedDefault(obj: Record<string, unknown>): boolean {
  return (
    asNumber(obj.widthPercent, 100) === 100 &&
    asNumber(obj.right, 0) === 0 &&
    asNumber(obj.bottom, 0) === 0 &&
    asNumber(obj.rotate, 0) === 0
  );
}

function normalizeCard(
  key: HomeServiceCardKey,
  raw: unknown,
): HomeServiceCardLayout {
  const base = DEFAULT_HOME_SERVICE_CARDS[key];
  const obj =
    raw && typeof raw === 'object' ? (raw as Record<string, unknown>) : {};
  if (
    (key === 'moreTop' || key === 'moreBottom') &&
    isPreviousStackedDefault(obj)
  ) {
    const kept =
      typeof obj.imageUrl === 'string' && obj.imageUrl.trim()
        ? obj.imageUrl.trim()
        : base.imageUrl;
    return { ...base, imageUrl: kept };
  }
  let imageUrl =
    typeof obj.imageUrl === 'string' && obj.imageUrl.trim()
      ? obj.imageUrl.trim()
      : base.imageUrl;
  if (
    imageUrl.startsWith('/assets/home-services/') &&
    !imageUrl.includes('?')
  ) {
    imageUrl = `${imageUrl}?${ASSET_VER}`;
  }
  return {
    imageUrl,
    widthPercent: clamp(asNumber(obj.widthPercent, base.widthPercent), 40, 160),
    right: clamp(asNumber(obj.right, base.right), -80, 40),
    bottom: clamp(asNumber(obj.bottom, base.bottom), -80, 40),
    rotate: clamp(asNumber(obj.rotate, base.rotate), -30, 30),
  };
}

/** Merge partial admin JSON over defaults; always returns a full map. */
export function normalizeHomeServiceCards(raw: unknown): HomeServiceCards {
  const obj =
    raw && typeof raw === 'object' ? (raw as Record<string, unknown>) : {};
  const out = {} as HomeServiceCards;
  for (const key of HOME_SERVICE_CARD_KEYS) {
    out[key] = normalizeCard(key, obj[key]);
  }
  return out;
}
