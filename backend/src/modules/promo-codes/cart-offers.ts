export type CartOfferSettings = {
  free_delivery_threshold: number;
  first_order_enabled: boolean;
  first_order_type: 'PERCENTAGE' | 'FIXED';
  first_order_value: number;
  happy_hour_enabled: boolean;
  happy_hour_start: string;
  happy_hour_end: string;
  happy_hour_percent: number;
};

export function tashkentMinutes(date = new Date()): number {
  const shifted = new Date(date.getTime() + 5 * 60 * 60 * 1000);
  return shifted.getUTCHours() * 60 + shifted.getUTCMinutes();
}

export function parseClock(value: string): number | null {
  const match = /^(\d{1,2}):(\d{2})$/.exec(value.trim());
  if (!match) return null;
  const hours = Number(match[1]);
  const minutes = Number(match[2]);
  if (hours > 23 || minutes > 59) return null;
  return hours * 60 + minutes;
}

export function isHappyHourNow(start: string, end: string, date = new Date()): boolean {
  const from = parseClock(start);
  const to = parseClock(end);
  if (from == null || to == null || from === to) return false;
  const now = tashkentMinutes(date);
  if (from < to) return now >= from && now < to;
  return now >= from || now < to;
}

export function moneyOff(
  type: 'PERCENTAGE' | 'FIXED',
  value: number,
  subtotal: number,
): number {
  if (value <= 0 || subtotal <= 0) return 0;
  const raw = type === 'FIXED' ? value : (subtotal * value) / 100;
  return Math.min(Math.round(raw), Math.round(subtotal));
}
