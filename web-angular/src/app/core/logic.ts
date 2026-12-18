export const PRAYERS = ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'] as const;
export type PrayerName = (typeof PRAYERS)[number];
export type Day = Record<PrayerName, Date>;

export const LABELS: Record<PrayerName, [string, string]> = {
  Fajr: ['Fajr', 'الفجر'], Sunrise: ['Chourouk', 'الشروق'], Dhuhr: ['Dhuhr', 'الظهر'],
  Asr: ['Asr', 'العصر'], Maghrib: ['Maghrib', 'المغرب'], Isha: ['Icha', 'العشاء'],
};

export function nextPrayer(days: Day[], now: Date): { name: PrayerName; time: Date } | null {
  for (const d of days)
    for (const name of PRAYERS)
      if (name !== 'Sunrise' && d[name] > now) return { name, time: d[name] };
  return null;
}

export function countdown(ms: number): string {
  const s = Math.max(0, Math.floor(ms / 1000));
  return [s / 3600, (s % 3600) / 60, s % 60].map((v) => String(Math.floor(v)).padStart(2, '0')).join(':');
}

/** Degrés à tourner (positif = vers la droite) pour faire face à la Qibla. */
export function qiblaTurn(qibla: number, heading: number): number {
  return ((qibla - heading + 540) % 360) - 180;
}

/** Format partagé avec le site actuel : "sourate:indexDuVerset" (index à partir de 0). */
export function toggleMark(marks: string[], surah: number, index: number): string[] {
  const key = `${surah}:${index}`;
  return marks.includes(key) ? marks.filter((m) => m !== key) : [...marks, key];
}
