/** All money in the app is integer paise. These helpers are the only place we format it. */

const whole = new Intl.NumberFormat("en-IN", { style: "currency", currency: "INR", maximumFractionDigits: 0 });
const exact = new Intl.NumberFormat("en-IN", { style: "currency", currency: "INR", minimumFractionDigits: 2 });

/** 123450 paise → "₹1,234.50"; 50000 → "₹500" */
export function formatINR(paise: number): string {
  if (!Number.isFinite(paise)) throw new Error("formatINR: not a finite number");
  const p = Math.round(paise);
  return (p % 100 === 0 ? whole : exact).format(p / 100);
}

/** "₹1,234.50" style input (or plain "1234.5") → 123450 paise. Returns null if invalid. */
export function rupeesToPaise(input: string | number): number | null {
  const n = typeof input === "number" ? input : Number(String(input).replace(/[₹,\s]/g, ""));
  if (!Number.isFinite(n) || n < 0) return null;
  return Math.round(n * 100);
}
