import { describe, expect, it } from 'vitest';
import { countdown, nextPrayer, qiblaTurn, toggleMark } from './logic';
// @ts-ignore script Node sans types
import { assertPublicKey } from '../../../scripts/key-guard.mjs';

const day = (d: string) => ({
  Fajr: new Date(`2026-12-${d}T05:00:00Z`), Sunrise: new Date(`2026-12-${d}T06:30:00Z`),
  Dhuhr: new Date(`2026-12-${d}T11:00:00Z`), Asr: new Date(`2026-12-${d}T14:00:00Z`),
  Maghrib: new Date(`2026-12-${d}T16:00:00Z`), Isha: new Date(`2026-12-${d}T18:00:00Z`),
});

describe('logique Wakti', () => {
  it('prochaine prière : ignore le lever du soleil', () => {
    expect(nextPrayer([day('18')], new Date('2026-12-18T06:00:00Z'))?.name).toBe('Dhuhr');
  });
  it('après Isha : Fajr du lendemain', () => {
    const n = nextPrayer([day('18'), day('19')], new Date('2026-12-18T20:00:00Z'));
    expect(n?.name).toBe('Fajr');
    expect(n?.time.toISOString()).toBe('2026-12-19T05:00:00.000Z');
  });
  it('compte à rebours, jamais négatif', () => {
    expect(countdown(3_723_000)).toBe('01:02:03');
    expect(countdown(-5)).toBe('00:00:00');
  });
  it('écart Qibla entre -180 et 180', () => {
    expect(qiblaTurn(10, 350)).toBe(20);
    expect(qiblaTurn(350, 10)).toBe(-20);
  });
  it('marque-pages au même format que le site actuel', () => {
    expect(toggleMark([], 2, 254)).toEqual(['2:254']);
    expect(toggleMark(['2:254'], 2, 254)).toEqual([]);
  });
  it('refuse les clés Supabase secrètes', () => {
    const service = 'eyJhbGciOiJIUzI1NiJ9.' + btoa('{"role":"service_role"}') + '.x';
    expect(() => assertPublicKey('sb_secret_abc')).toThrow();
    expect(() => assertPublicKey(service)).toThrow();
    expect(() => assertPublicKey('sb_publishable_abc')).not.toThrow();
    expect(() => assertPublicKey('')).not.toThrow();
  });
});
